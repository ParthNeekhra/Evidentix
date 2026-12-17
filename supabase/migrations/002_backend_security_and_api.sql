-- SupplyProof backend: profile provisioning, access control, and API operations.

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  INSERT INTO public.profiles (
    id,
    email,
    full_name,
    company_name,
    phone,
    business_address,
    role
  )
  VALUES (
    NEW.id,
    NEW.email,
    NULLIF(NEW.raw_user_meta_data ->> 'full_name', ''),
    NULLIF(NEW.raw_user_meta_data ->> 'company_name', ''),
    NULLIF(NEW.raw_user_meta_data ->> 'phone', ''),
    NULLIF(NEW.raw_user_meta_data ->> 'business_address', ''),
    COALESCE(NULLIF(NEW.raw_user_meta_data ->> 'role', ''), 'shopkeeper')
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

CREATE OR REPLACE FUNCTION public.protect_profile_identity()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.id IS DISTINCT FROM OLD.id OR NEW.role IS DISTINCT FROM OLD.role THEN
    RAISE EXCEPTION 'Profile identity and role cannot be changed';
  END IF;
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS protect_profile_identity_before_update ON public.profiles;
CREATE TRIGGER protect_profile_identity_before_update
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.protect_profile_identity();

CREATE OR REPLACE FUNCTION public.protect_connection_identity()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.supplier_id IS DISTINCT FROM OLD.supplier_id
     OR NEW.shopkeeper_id IS DISTINCT FROM OLD.shopkeeper_id
     OR NEW.invitation_id IS DISTINCT FROM OLD.invitation_id THEN
    RAISE EXCEPTION 'Connection parties and invitation cannot be changed';
  END IF;
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS protect_connection_identity_before_update ON public.business_connections;
CREATE TRIGGER protect_connection_identity_before_update
  BEFORE UPDATE ON public.business_connections
  FOR EACH ROW EXECUTE FUNCTION public.protect_connection_identity();

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

DO $$
DECLARE
  table_name TEXT;
BEGIN
  FOREACH table_name IN ARRAY ARRAY[
    'business_connections',
    'shipments',
    'disputes',
    'acknowledgement_tracking'
  ]
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS set_updated_at_before_update ON public.%I', table_name);
    EXECUTE format(
      'CREATE TRIGGER set_updated_at_before_update BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.set_updated_at()',
      table_name
    );
  END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION public.is_shipment_party(target_shipment_id UUID)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.shipments shipment
    WHERE shipment.id = target_shipment_id
      AND auth.uid() IN (shipment.supplier_id, shipment.shopkeeper_id)
  );
$$;

CREATE OR REPLACE FUNCTION public.is_dispute_party(target_dispute_id UUID)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.disputes dispute
    WHERE dispute.id = target_dispute_id
      AND auth.uid() IN (dispute.supplier_id, dispute.shopkeeper_id)
  );
$$;

CREATE OR REPLACE FUNCTION public.create_connection_invitation()
RETURNS public.connection_invitations
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  created_invitation public.connection_invitations;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'supplier'
  ) THEN
    RAISE EXCEPTION 'Only supplier accounts can create invitations';
  END IF;

  INSERT INTO public.connection_invitations (supplier_id, code)
  VALUES (auth.uid(), upper(encode(gen_random_bytes(6), 'hex')))
  RETURNING * INTO created_invitation;

  RETURN created_invitation;
END;
$$;

CREATE OR REPLACE FUNCTION public.accept_connection_invitation(invitation_code TEXT)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  invitation public.connection_invitations;
  connection_id UUID;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'shopkeeper'
  ) THEN
    RAISE EXCEPTION 'Only shopkeeper accounts can accept invitations';
  END IF;

  SELECT * INTO invitation
  FROM public.connection_invitations
  WHERE code = upper(trim(invitation_code))
    AND is_active
    AND expires_at > NOW();

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation code is invalid or expired';
  END IF;

  INSERT INTO public.business_connections (
    supplier_id,
    shopkeeper_id,
    invitation_id
  )
  VALUES (invitation.supplier_id, auth.uid(), invitation.id)
  ON CONFLICT (supplier_id, shopkeeper_id) DO NOTHING;

  SELECT id INTO connection_id
  FROM public.business_connections
  WHERE supplier_id = invitation.supplier_id
    AND shopkeeper_id = auth.uid();

  RETURN connection_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.create_shipment_with_items(
  p_connection_id UUID,
  p_invoice_number TEXT,
  p_dispatch_date DATE,
  p_expected_delivery_date DATE,
  p_notes TEXT,
  p_items JSONB
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  connection_record public.business_connections;
  created_shipment public.shipments;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication is required';
  END IF;

  SELECT * INTO connection_record
  FROM public.business_connections
  WHERE id = p_connection_id
    AND supplier_id = auth.uid()
    AND status = 'approved';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'An approved supplier connection is required';
  END IF;

  IF NULLIF(trim(p_invoice_number), '') IS NULL THEN
    RAISE EXCEPTION 'Invoice number is required';
  END IF;

  IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' THEN
    RAISE EXCEPTION 'Shipment items must be a JSON array';
  END IF;

  IF jsonb_array_length(p_items) < 1 OR jsonb_array_length(p_items) > 500 THEN
    RAISE EXCEPTION 'Shipment must contain between 1 and 500 items';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM jsonb_to_recordset(p_items) AS item(
      product_name TEXT,
      sku TEXT,
      dispatched_qty INTEGER,
      unit TEXT,
      unit_price NUMERIC
    )
    WHERE NULLIF(trim(item.product_name), '') IS NULL
       OR NULLIF(trim(item.sku), '') IS NULL
       OR item.dispatched_qty IS NULL OR item.dispatched_qty <= 0
       OR item.unit_price < 0
  ) THEN
    RAISE EXCEPTION 'Shipment items contain invalid product, SKU, quantity, or price values';
  END IF;

  INSERT INTO public.shipments (
    shipment_code,
    supplier_id,
    shopkeeper_id,
    connection_id,
    invoice_number,
    dispatch_date,
    expected_delivery_date,
    notes,
    qr_payload
  )
  VALUES (
    'SP-' || to_char(CURRENT_DATE, 'YYYYMMDD') || '-' ||
      upper(substr(replace(gen_random_uuid()::TEXT, '-', ''), 1, 8)),
    auth.uid(),
    connection_record.shopkeeper_id,
    connection_record.id,
    trim(p_invoice_number),
    p_dispatch_date,
    p_expected_delivery_date,
    NULLIF(trim(p_notes), ''),
    '{}'
  )
  RETURNING * INTO created_shipment;

  UPDATE public.shipments
  SET qr_payload = jsonb_build_object(
    'shipment_id', created_shipment.id,
    'shipment_code', created_shipment.shipment_code
  )::TEXT
  WHERE id = created_shipment.id
  RETURNING * INTO created_shipment;

  INSERT INTO public.shipment_items (
    shipment_id,
    product_name,
    sku,
    barcode,
    dispatched_qty,
    unit,
    unit_price
  )
  SELECT
    created_shipment.id,
    trim(item.product_name),
    trim(item.sku),
    NULLIF(trim(item.barcode), ''),
    item.dispatched_qty,
    COALESCE(NULLIF(trim(item.unit), ''), 'units'),
    item.unit_price
  FROM jsonb_to_recordset(p_items) AS item(
    product_name TEXT,
    sku TEXT,
    barcode TEXT,
    dispatched_qty INTEGER,
    unit TEXT,
    unit_price NUMERIC
  );

  RETURN jsonb_build_object(
    'id', created_shipment.id,
    'shipment_code', created_shipment.shipment_code,
    'status', created_shipment.status
  );
END;
$$;

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.connection_invitations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_connections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shipments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shipment_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.delivery_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.evidence_files ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.disputes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.dispute_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.acknowledgement_tracking ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_inspections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY profiles_select_related ON public.profiles
  FOR SELECT TO authenticated
  USING (
    id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.business_connections connection
      WHERE connection.status IN ('pending', 'approved')
        AND auth.uid() IN (connection.supplier_id, connection.shopkeeper_id)
        AND profiles.id IN (connection.supplier_id, connection.shopkeeper_id)
    )
  );
CREATE POLICY profiles_update_self ON public.profiles
  FOR UPDATE TO authenticated
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

CREATE POLICY invitations_select_supplier ON public.connection_invitations
  FOR SELECT TO authenticated
  USING (supplier_id = auth.uid());

CREATE POLICY connections_select_party ON public.business_connections
  FOR SELECT TO authenticated
  USING (auth.uid() IN (supplier_id, shopkeeper_id));
CREATE POLICY connections_update_supplier ON public.business_connections
  FOR UPDATE TO authenticated
  USING (supplier_id = auth.uid() AND status = 'pending')
  WITH CHECK (supplier_id = auth.uid() AND status IN ('approved', 'rejected'));

CREATE POLICY shipments_select_party ON public.shipments
  FOR SELECT TO authenticated
  USING (auth.uid() IN (supplier_id, shopkeeper_id));

CREATE POLICY shipment_items_select_party ON public.shipment_items
  FOR SELECT TO authenticated
  USING (public.is_shipment_party(shipment_id));
CREATE POLICY shipment_items_insert_draft_supplier ON public.shipment_items
  FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.shipments shipment
    WHERE shipment.id = shipment_id
      AND shipment.supplier_id = auth.uid()
      AND shipment.status = 'draft'
  ));

CREATE POLICY delivery_reports_select_party ON public.delivery_reports
  FOR SELECT TO authenticated
  USING (public.is_shipment_party(shipment_id));
CREATE POLICY delivery_reports_insert_inspector ON public.delivery_reports
  FOR INSERT TO authenticated
  WITH CHECK (
    inspector_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.shipments shipment
      JOIN public.shipment_items item ON item.shipment_id = shipment.id
      WHERE shipment.id = public.delivery_reports.shipment_id
        AND item.id = public.delivery_reports.shipment_item_id
        AND shipment.shopkeeper_id = auth.uid()
        AND shipment.status IN ('dispatched', 'in_inspection')
    )
  );

CREATE POLICY evidence_select_party ON public.evidence_files
  FOR SELECT TO authenticated
  USING (public.is_shipment_party(shipment_id));
CREATE POLICY evidence_insert_party ON public.evidence_files
  FOR INSERT TO authenticated
  WITH CHECK (
    uploader_id = auth.uid()
    AND public.is_shipment_party(shipment_id)
  );

CREATE POLICY disputes_select_party ON public.disputes
  FOR SELECT TO authenticated
  USING (auth.uid() IN (supplier_id, shopkeeper_id));
CREATE POLICY disputes_insert_shopkeeper ON public.disputes
  FOR INSERT TO authenticated
  WITH CHECK (
    shopkeeper_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.shipments shipment
      WHERE shipment.id = shipment_id
        AND shipment.supplier_id = disputes.supplier_id
        AND shipment.shopkeeper_id = auth.uid()
        AND shipment.status IN ('in_inspection', 'disputed')
    )
  );

CREATE POLICY dispute_messages_select_party ON public.dispute_messages
  FOR SELECT TO authenticated
  USING (public.is_dispute_party(dispute_id));
CREATE POLICY dispute_messages_insert_party ON public.dispute_messages
  FOR INSERT TO authenticated
  WITH CHECK (
    sender_id = auth.uid()
    AND public.is_dispute_party(dispute_id)
  );

CREATE POLICY acknowledgement_select_party ON public.acknowledgement_tracking
  FOR SELECT TO authenticated
  USING (auth.uid() IN (supplier_id, shopkeeper_id));

CREATE POLICY ai_inspections_select_party ON public.ai_inspections
  FOR SELECT TO authenticated
  USING (
    (shipment_id IS NOT NULL AND public.is_shipment_party(shipment_id))
    OR (dispute_id IS NOT NULL AND public.is_dispute_party(dispute_id))
  );
CREATE POLICY ai_inspections_insert_party ON public.ai_inspections
  FOR INSERT TO authenticated
  WITH CHECK (
    requested_by = auth.uid()
    AND shipment_id IS NOT NULL
    AND public.is_shipment_party(shipment_id)
  );

CREATE POLICY email_logs_select_party ON public.email_logs
  FOR SELECT TO authenticated
  USING (
    recipient_id = auth.uid()
    OR (shipment_id IS NOT NULL AND public.is_shipment_party(shipment_id))
    OR (dispute_id IS NOT NULL AND public.is_dispute_party(dispute_id))
  );

CREATE POLICY activity_logs_select_related ON public.activity_logs
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR (shipment_id IS NOT NULL AND public.is_shipment_party(shipment_id))
  );
CREATE POLICY activity_logs_insert_self ON public.activity_logs
  FOR INSERT TO authenticated
  WITH CHECK (
    user_id = auth.uid()
    AND (shipment_id IS NULL OR public.is_shipment_party(shipment_id))
  );

REVOKE ALL ON FUNCTION public.create_connection_invitation() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_connection_invitation() TO authenticated;
REVOKE ALL ON FUNCTION public.accept_connection_invitation(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.accept_connection_invitation(TEXT) TO authenticated;
REVOKE ALL ON FUNCTION public.create_shipment_with_items(UUID, TEXT, DATE, DATE, TEXT, JSONB) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_shipment_with_items(UUID, TEXT, DATE, DATE, TEXT, JSONB) TO authenticated;
REVOKE ALL ON FUNCTION public.is_shipment_party(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_shipment_party(UUID) TO authenticated;
REVOKE ALL ON FUNCTION public.is_dispute_party(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_dispute_party(UUID) TO authenticated;

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'evidence',
  'evidence',
  FALSE,
  10485760,
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
)
ON CONFLICT (id) DO UPDATE SET
  public = FALSE,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

CREATE POLICY evidence_storage_read_party ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'evidence'
    AND public.is_shipment_party((storage.foldername(name))[1]::UUID)
  );
CREATE POLICY evidence_storage_upload_party ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'evidence'
    AND public.is_shipment_party((storage.foldername(name))[1]::UUID)
  );
