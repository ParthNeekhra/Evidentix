export const USER_ROLES = {
  SUPPLIER: 'supplier',
  SHOPKEEPER: 'shopkeeper',
};

export const ROLE_LABELS = {
  [USER_ROLES.SUPPLIER]: 'Supplier',
  [USER_ROLES.SHOPKEEPER]: 'Shopkeeper',
};

export const MAIN_NAV_ITEMS = [
  { key: 'dashboard', label: 'Dashboard', path: '/dashboard', icon: 'LayoutDashboard' },
  { key: 'connections', label: 'Connections', path: '/connections', icon: 'Handshake' },
  { key: 'shipments', label: 'Shipments', path: '/shipments', icon: 'Package' },
  { key: 'inspection', label: 'Delivery Inspection', path: '/inspection', icon: 'ClipboardCheck' },
  { key: 'disputes', label: 'Disputes', path: '/disputes', icon: 'AlertTriangle' },
  { key: 'evidence', label: 'Evidence', path: '/evidence', icon: 'FileImage' },
  { key: 'ai-inspection', label: 'AI Inspection', path: '/ai-inspection', icon: 'Sparkles' },
  { key: 'activity', label: 'Activity History', path: '/activity', icon: 'History' },
  { key: 'reports', label: 'Reports', path: '/reports', icon: 'BarChart3' },
  { key: 'settings', label: 'Settings', path: '/settings', icon: 'Settings' },
];

export const SHIPMENT_STATUS_META = {
  draft: { label: 'Draft', variant: 'neutral' },
  dispatched: { label: 'Dispatched', variant: 'info' },
  in_inspection: { label: 'Pending Inspection', variant: 'warning' },
  verified: { label: 'Verified Good', variant: 'success' },
  disputed: { label: 'Disputed / Issues', variant: 'danger' },
  resolved: { label: 'Resolved', variant: 'success' },
};

export const DISPUTE_STATUS_META = {
  submitted: { label: 'Submitted', variant: 'info' },
  awaiting_acknowledgement: { label: 'Awaiting Acknowledgement', variant: 'warning' },
  acknowledged: { label: 'Acknowledged', variant: 'navy' },
  under_review: { label: 'Under Review', variant: 'warning' },
  accepted: { label: 'Accepted', variant: 'success' },
  rejected: { label: 'Rejected', variant: 'danger' },
  replacement_proposed: { label: 'Replacement Proposed', variant: 'info' },
  refund_proposed: { label: 'Refund Proposed', variant: 'info' },
  resolved: { label: 'Resolved', variant: 'success' },
};

export const EVIDENCE_CONSTRAINTS = {
  MAX_FILE_SIZE_BYTES: 10 * 1024 * 1024, // 10 MB
  ACCEPTED_IMAGE_TYPES: ['image/jpeg', 'image/png', 'image/webp'],
  ACCEPTED_DOC_TYPES: ['application/pdf', 'image/jpeg', 'image/png', 'image/webp'],
};
