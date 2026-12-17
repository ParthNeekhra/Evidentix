-- ============================================================================
-- SupplyProof (Evidentix) — Migration 001: Core Schema & Constraints
-- Run this first in Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. PROFILES (extends auth.users; role is locked after creation)
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  company_name TEXT NOT NULL,
  phone TEXT NOT NULL,
  business_address TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('supplier', 'shopkeeper')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);

-- 2. CONNECTION INVITATIONS (Supplier generates unique code)
CREATE TABLE IF NOT EXISTS public.connection_invitations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  supplier_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  code TEXT NOT NULL UNIQUE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  expires_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '7 days'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_invitations_supplier ON public.connection_invitations(supplier_id);
CREATE INDEX IF NOT EXISTS idx_invitations_code ON public.connection_invitations(code);

-- 3. BUSINESS CONNECTIONS (Mutual approval required before shipments)
CREATE TABLE IF NOT EXISTS public.business_connections (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  supplier_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  shopkeeper_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  invitation_id UUID REFERENCES public.connection_invitations(id) ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_supplier_shopkeeper UNIQUE (supplier_id, shopkeeper_id),
  CONSTRAINT chk_distinct_parties CHECK (supplier_id <> shopkeeper_id)
);

CREATE INDEX IF NOT EXISTS idx_connections_supplier ON public.business_connections(supplier_id, status);
CREATE INDEX IF NOT EXISTS idx_connections_shopkeeper ON public.business_connections(shopkeeper_id, status);

-- 4. SHIPMENTS
CREATE TABLE IF NOT EXISTS public.shipments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shipment_code TEXT NOT NULL UNIQUE,
  supplier_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  shopkeeper_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  connection_id UUID NOT NULL REFERENCES public.business_connections(id) ON DELETE RESTRICT,
  invoice_number TEXT NOT NULL,
  dispatch_date DATE NOT NULL,
  expected_delivery_date DATE,
  notes TEXT,
  status TEXT NOT NULL DEFAULT 'draft' CHECK (
    status IN ('draft', 'dispatched', 'in_inspection', 'verified', 'disputed', 'resolved')
  ),
  qr_payload TEXT NOT NULL,
  dispatched_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_shipment_dates CHECK (
    expected_delivery_date IS NULL OR expected_delivery_date >= dispatch_date
  )
);

CREATE INDEX IF NOT EXISTS idx_shipments_supplier ON public.shipments(supplier_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_shipments_shopkeeper ON public.shipments(shopkeeper_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_shipments_status ON public.shipments(status);

-- 5. SHIPMENT ITEMS (Multiple products per shipment)
CREATE TABLE IF NOT EXISTS public.shipment_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shipment_id UUID NOT NULL REFERENCES public.shipments(id) ON DELETE CASCADE,
  product_name TEXT NOT NULL,
  sku TEXT NOT NULL,
  barcode TEXT,
  dispatched_qty INTEGER NOT NULL CHECK (dispatched_qty > 0),
  unit TEXT NOT NULL DEFAULT 'units',
  unit_price NUMERIC(12, 2) CHECK (unit_price IS NULL OR unit_price >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_shipment_items_shipment ON public.shipment_items(shipment_id);

-- 6. DELIVERY REPORTS (Server-enforced quantity math)
CREATE TABLE IF NOT EXISTS public.delivery_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shipment_id UUID NOT NULL REFERENCES public.shipments(id) ON DELETE CASCADE,
  shipment_item_id UUID NOT NULL REFERENCES public.shipment_items(id) ON DELETE CASCADE,
  inspector_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  dispatched_qty INTEGER NOT NULL CHECK (dispatched_qty > 0),
  good_qty INTEGER NOT NULL CHECK (good_qty >= 0),
  damaged_qty INTEGER NOT NULL CHECK (damaged_qty >= 0),
  physically_received_qty INTEGER GENERATED ALWAYS AS (good_qty + damaged_qty) STORED,
  missing_qty INTEGER GENERATED ALWAYS AS (dispatched_qty - (good_qty + damaged_qty)) STORED,
  condition_status TEXT NOT NULL CHECK (
    condition_status IN ('completely_good', 'partially_damaged', 'missing_products', 'mixed_condition')
  ),
  inspection_notes TEXT,
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_received_not_exceed_dispatched CHECK (good_qty + damaged_qty <= dispatched_qty),
  CONSTRAINT uq_report_per_item UNIQUE (shipment_id, shipment_item_id)
);

CREATE INDEX IF NOT EXISTS idx_delivery_reports_shipment ON public.delivery_reports(shipment_id);

-- 7. EVIDENCE FILES (Private Storage metadata + SHA-256 hash, append-only)
CREATE TABLE IF NOT EXISTS public.evidence_files (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shipment_id UUID NOT NULL REFERENCES public.shipments(id) ON DELETE CASCADE,
  delivery_report_id UUID REFERENCES public.delivery_reports(id) ON DELETE SET NULL,
  uploader_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  evidence_category TEXT NOT NULL CHECK (
    evidence_category IN (
      'damaged_product',
      'packaging',
      'missing_document',
      'invoice',
      'product_photo',
      'additional'
    )
  ),
  file_name TEXT NOT NULL,
  file_type TEXT NOT NULL,
  file_size_bytes BIGINT NOT NULL CHECK (file_size_bytes > 0 AND file_size_bytes <= 10485760),
  storage_bucket TEXT NOT NULL DEFAULT 'evidence',
  storage_path TEXT NOT NULL UNIQUE,
  sha256_hash TEXT NOT NULL,
  is_preserved BOOLEAN NOT NULL DEFAULT TRUE,
  uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_evidence_shipment ON public.evidence_files(shipment_id);

-- 8. DISPUTES
CREATE TABLE IF NOT EXISTS public.disputes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shipment_id UUID NOT NULL REFERENCES public.shipments(id) ON DELETE CASCADE,
  delivery_report_id UUID REFERENCES public.delivery_reports(id) ON DELETE SET NULL,
  supplier_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  shopkeeper_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  total_damaged_qty INTEGER NOT NULL DEFAULT 0 CHECK (total_damaged_qty >= 0),
  total_missing_qty INTEGER NOT NULL DEFAULT 0 CHECK (total_missing_qty >= 0),
  status TEXT NOT NULL DEFAULT 'awaiting_acknowledgement' CHECK (
    status IN (
      'submitted',
      'awaiting_acknowledgement',
      'acknowledged',
      'under_review',
      'accepted',
      'rejected',
      'replacement_proposed',
      'refund_proposed',
      'resolved'
    )
  ),
  resolution_type TEXT CHECK (resolution_type IN ('replacement', 'refund', 'rejected', 'other')),
  supplier_response TEXT,
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_disputes_supplier ON public.disputes(supplier_id, status);
CREATE INDEX IF NOT EXISTS idx_disputes_shopkeeper ON public.disputes(shopkeeper_id, status);
CREATE INDEX IF NOT EXISTS idx_disputes_shipment ON public.disputes(shipment_id);

-- 9. DISPUTE MESSAGES (Immutable chronological timeline)
CREATE TABLE IF NOT EXISTS public.dispute_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  dispute_id UUID NOT NULL REFERENCES public.disputes(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  message TEXT NOT NULL,
  action_type TEXT NOT NULL DEFAULT 'comment' CHECK (
    action_type IN ('comment', 'status_change', 'proposal', 'escalation')
  ),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_dispute_messages_dispute ON public.dispute_messages(dispute_id, created_at ASC);

-- 10. ACKNOWLEDGEMENT TRACKING (24h reminder & 48h escalation UTC tracking)
CREATE TABLE IF NOT EXISTS public.acknowledgement_tracking (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  dispute_id UUID NOT NULL UNIQUE REFERENCES public.disputes(id) ON DELETE CASCADE,
  shipment_id UUID NOT NULL REFERENCES public.shipments(id) ON DELETE CASCADE,
  supplier_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  shopkeeper_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deadline_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '24 hours'),
  acknowledged_at TIMESTAMPTZ,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (
    status IN ('pending', 'acknowledged', 'overdue', 'escalated')
  ),
  reminder_sent_at TIMESTAMPTZ,
  escalation_sent_at TIMESTAMPTZ,
  reminder_count INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ack_tracking_pending ON public.acknowledgement_tracking(status, deadline_at);

-- 11. AI INSPECTIONS (Human-reviewable Gemini outputs)
CREATE TABLE IF NOT EXISTS public.ai_inspections (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shipment_id UUID REFERENCES public.shipments(id) ON DELETE CASCADE,
  evidence_file_id UUID REFERENCES public.evidence_files(id) ON DELETE SET NULL,
  dispute_id UUID REFERENCES public.disputes(id) ON DELETE SET NULL,
  requested_by UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  feature_type TEXT NOT NULL CHECK (
    feature_type IN (
      'damage_image_analysis',
      'complaint_generator',
      'discrepancy_analysis',
      'supplier_performance'
    )
  ),
  model_name TEXT NOT NULL DEFAULT 'gemini-2.5-flash',
  output_json JSONB NOT NULL,
  is_ai_generated BOOLEAN NOT NULL DEFAULT TRUE,
  human_reviewed BOOLEAN NOT NULL DEFAULT FALSE,
  reviewed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ai_inspections_shipment ON public.ai_inspections(shipment_id, created_at DESC);

-- 12. EMAIL LOGS (Resend delivery tracking, separate from supplier acknowledgement)
CREATE TABLE IF NOT EXISTS public.email_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shipment_id UUID REFERENCES public.shipments(id) ON DELETE SET NULL,
  dispute_id UUID REFERENCES public.disputes(id) ON DELETE SET NULL,
  recipient_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  recipient_email TEXT NOT NULL,
  event_type TEXT NOT NULL,
  subject TEXT NOT NULL,
  provider TEXT NOT NULL DEFAULT 'resend',
  provider_message_id TEXT,
  delivery_status TEXT NOT NULL DEFAULT 'queued' CHECK (
    delivery_status IN ('queued', 'sent', 'failed')
  ),
  error_message TEXT,
  sent_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_email_logs_shipment ON public.email_logs(shipment_id, sent_at DESC);

-- 13. ACTIVITY LOGS (Append-only audit trail)
CREATE TABLE IF NOT EXISTS public.activity_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  shipment_id UUID REFERENCES public.shipments(id) ON DELETE CASCADE,
  action_type TEXT NOT NULL,
  details JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_activity_logs_shipment ON public.activity_logs(shipment_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_activity_logs_user ON public.activity_logs(user_id, created_at DESC);
