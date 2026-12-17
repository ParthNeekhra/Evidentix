import React, { useState } from 'react';
import { toast } from 'sonner';
import {
  ShieldCheck,
  Package,
  ClipboardCheck,
  AlertTriangle,
  CheckCircle2,
  Clock,
  Search,
  Plus,
  Layers,
  Database,
  Sparkles,
  Mail,
} from 'lucide-react';
import {
  Button,
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
  CardFooter,
  Badge,
  Input,
  Select,
  Textarea,
  Table,
  TableHeader,
  TableBody,
  TableRow,
  TableHead,
  TableCell,
  Modal,
  StatCard,
  EmptyState,
} from '@/components/ui';
import { isSupabaseConfigured } from '@/services/supabaseClient';

const SAMPLE_DESIGN_ROWS = [
  {
    id: 'SP-20261217-001',
    partner: 'Metro Retail Mart',
    items: 100,
    statusLabel: 'Verified Good',
    variant: 'success',
  },
  {
    id: 'SP-20261217-002',
    partner: 'CityFresh Groceries',
    items: 48,
    statusLabel: 'Pending Inspection',
    variant: 'warning',
  },
  {
    id: 'SP-20261217-003',
    partner: 'Apex Pharma Store',
    items: 120,
    statusLabel: 'Damaged / Disputed',
    variant: 'danger',
  },
];

const SYSTEM_MODULES = [
  { name: 'PostgreSQL Schema & Row-Level Security', status: 'Implemented', icon: Database },
  { name: 'Supabase Authentication & API Integration', status: 'Implemented', icon: ShieldCheck },
  { name: 'Authenticated Backend Edge Functions', status: 'Implemented', icon: Layers },
  { name: 'Phase 7: Resend + 24h Cron', status: 'Planned', icon: Mail },
  { name: 'Phase 8: Gemini Vision AI', status: 'Planned', icon: Sparkles },
];

export default function DesignSystemPage() {
  const [modalOpen, setModalOpen] = useState(false);
  const [activeTab, setActiveTab] = useState('components');
  const [searchQuery, setSearchQuery] = useState('');
  const [roleValue, setRoleValue] = useState('supplier');
  const [noteValue, setNoteValue] = useState('');
  const [formError, setFormError] = useState('');

  const filteredRows = SAMPLE_DESIGN_ROWS.filter(
    (row) =>
      row.id.toLowerCase().includes(searchQuery.toLowerCase()) ||
      row.partner.toLowerCase().includes(searchQuery.toLowerCase())
  );

  function handleValidateDemo(e) {
    e.preventDefault();
    if (!noteValue.trim()) {
      setFormError('Please enter a verification note to test validation.');
      toast.error('Validation failed: verification note is required.');
      return;
    }
    setFormError('');
    toast.success(`Design system form validated for role: ${roleValue}`);
    setNoteValue('');
  }

  return (
    <div className="min-h-screen bg-surface-page text-slate-900">
      {/* Top Header */}
      <header className="bg-white border-b border-slate-200 sticky top-0 z-30">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between gap-4">
          <div className="flex items-center gap-3">
            <div className="h-9 w-9 rounded-lg bg-navy-900 text-white flex items-center justify-center shadow-sm">
              <ShieldCheck className="h-5 w-5" />
            </div>
            <div>
              <div className="flex items-center gap-2">
                <span className="font-bold text-base tracking-tight text-navy-950">
                  SupplyProof
                </span>
                <Badge variant="navy">Backend Foundation</Badge>
              </div>
              <p className="text-xs text-slate-500 hidden sm:block">
                Evidentix — Architecture &amp; Design System Foundation
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2">
            <Badge variant={isSupabaseConfigured ? 'success' : 'warning'} dot>
              {isSupabaseConfigured ? 'Supabase Credentials Detected' : 'Supabase Setup Required'}
            </Badge>
            <Button
              size="sm"
              variant="primary"
              leftIcon={Plus}
              onClick={() => setModalOpen(true)}
            >
              Test Modal
            </Button>
          </div>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-8">
        {/* Phase Banner */}
        <Card className="bg-white">
          <CardContent className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
            <div>
              <h1 className="text-xl sm:text-2xl font-bold text-slate-900">
                Design System &amp; Workspace Verification
              </h1>
              <p className="text-sm text-slate-600 mt-1 max-w-2xl">
                Reusable UI primitives are ready, alongside the Supabase schema,
                row-level security, authentication, and Edge Function API foundation.
                Deploy the migrations and functions to activate the live backend.
              </p>
            </div>

            <div className="flex items-center gap-2 bg-slate-100 p-1 rounded-lg self-start">
              <button
                type="button"
                onClick={() => setActiveTab('components')}
                className={`px-3 py-1.5 text-xs font-medium rounded-md transition-colors cursor-pointer ${
                  activeTab === 'components'
                    ? 'bg-white text-slate-900 shadow-sm'
                    : 'text-slate-600 hover:text-slate-900'
                }`}
              >
                UI Components
              </button>
              <button
                type="button"
                onClick={() => setActiveTab('architecture')}
                className={`px-3 py-1.5 text-xs font-medium rounded-md transition-colors cursor-pointer ${
                  activeTab === 'architecture'
                    ? 'bg-white text-slate-900 shadow-sm'
                    : 'text-slate-600 hover:text-slate-900'
                }`}
              >
                Module Readiness
              </button>
            </div>
          </CardContent>
        </Card>

        {activeTab === 'components' ? (
          <>
            {/* KPI Stat Cards */}
            <section aria-label="KPI Cards Preview">
              <h2 className="text-sm font-semibold uppercase tracking-wider text-slate-500 mb-3">
                1. KPI Stat Cards &amp; Semantic Colors
              </h2>
              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                <StatCard
                  title="Total Shipments"
                  value="1,284"
                  subtitle="Preview token: Navy Primary"
                  icon={Package}
                  tone="navy"
                />
                <StatCard
                  title="Verified Deliveries"
                  value="1,192"
                  subtitle="Preview token: Success Green"
                  icon={CheckCircle2}
                  tone="success"
                />
                <StatCard
                  title="Pending Inspections"
                  value="64"
                  subtitle="Preview token: Pending Orange"
                  icon={Clock}
                  tone="warning"
                />
                <StatCard
                  title="Damaged / Disputed"
                  value="28"
                  subtitle="Preview token: Error Red"
                  icon={AlertTriangle}
                  tone="danger"
                />
              </div>
            </section>

            {/* Buttons & Badges + Interactive Form */}
            <section className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              <Card>
                <CardHeader>
                  <CardTitle>2. Buttons, Badges &amp; Toast Notifications</CardTitle>
                  <CardDescription>
                    Click any button to trigger live Sonner toast feedback.
                  </CardDescription>
                </CardHeader>
                <CardContent className="space-y-5">
                  <div className="flex flex-wrap gap-2.5">
                    <Button
                      variant="primary"
                      onClick={() => toast.info('Primary navy action clicked')}
                    >
                      Primary Action
                    </Button>
                    <Button
                      variant="secondary"
                      onClick={() => toast('Secondary neutral action clicked')}
                    >
                      Secondary
                    </Button>
                    <Button
                      variant="success"
                      onClick={() => toast.success('Delivery verified cleanly!')}
                    >
                      Approve
                    </Button>
                    <Button
                      variant="warning"
                      onClick={() => toast.warning('24h acknowledgement pending.')}
                    >
                      Pending
                    </Button>
                    <Button
                      variant="danger"
                      onClick={() => toast.error('Damaged items flagged.')}
                    >
                      Report Issue
                    </Button>
                  </div>

                  <div className="pt-4 border-t border-slate-100">
                    <p className="text-xs font-medium text-slate-500 uppercase tracking-wider mb-2.5">
                      Status Badges
                    </p>
                    <div className="flex flex-wrap gap-2">
                      <Badge variant="neutral" dot>Draft</Badge>
                      <Badge variant="info" dot>Dispatched</Badge>
                      <Badge variant="navy" dot>Acknowledged</Badge>
                      <Badge variant="warning" dot>Awaiting Inspection</Badge>
                      <Badge variant="success" dot>Resolved</Badge>
                      <Badge variant="danger" dot>Damaged / Overdue</Badge>
                    </div>
                  </div>
                </CardContent>
              </Card>

              <Card>
                <CardHeader>
                  <CardTitle>3. Form Controls &amp; Inline Validation</CardTitle>
                  <CardDescription>
                    Consistent labels, required stars, hints, and error states.
                  </CardDescription>
                </CardHeader>
                <form onSubmit={handleValidateDemo}>
                  <CardContent className="space-y-4">
                    <Select
                      label="Account Role Preview"
                      value={roleValue}
                      onChange={(e) => setRoleValue(e.target.value)}
                      options={[
                        { value: 'supplier', label: 'Supplier (Dispatch & Disputes)' },
                        { value: 'shopkeeper', label: 'Shopkeeper (Scan & Inspect)' },
                      ]}
                    />
                    <Textarea
                      label="Inspection Note"
                      required
                      placeholder="Try submitting empty to test error state, or enter a note..."
                      value={noteValue}
                      onChange={(e) => {
                        setNoteValue(e.target.value);
                        if (formError) setFormError('');
                      }}
                      error={formError}
                      hint="Demo-only validation; this form does not write to the database."
                    />
                  </CardContent>
                  <CardFooter>
                    <span className="text-xs text-slate-500">
                      Sample UI validation only
                    </span>
                    <Button type="submit" size="sm" leftIcon={ClipboardCheck}>
                      Validate Form
                    </Button>
                  </CardFooter>
                </form>
              </Card>
            </section>

            {/* Table + Empty State */}
            <section>
              <Card>
                <CardHeader
                  action={
                    <div className="w-64">
                      <Input
                        placeholder="Filter sample rows..."
                        leftIcon={Search}
                        value={searchQuery}
                        onChange={(e) => setSearchQuery(e.target.value)}
                      />
                    </div>
                  }
                >
                  <CardTitle>4. Responsive Business Table</CardTitle>
                  <CardDescription>
                    Static preview rows solely to verify table styling and search filtering.
                  </CardDescription>
                </CardHeader>
                {filteredRows.length > 0 ? (
                  <Table>
                    <TableHeader>
                      <TableRow>
                        <TableHead>Shipment ID</TableHead>
                        <TableHead>Business Partner</TableHead>
                        <TableHead>Total Qty</TableHead>
                        <TableHead>Status</TableHead>
                        <TableHead className="text-right">Action</TableHead>
                      </TableRow>
                    </TableHeader>
                    <TableBody>
                      {filteredRows.map((row) => (
                        <TableRow key={row.id}>
                          <TableCell className="font-mono text-xs font-semibold text-navy-900">
                            {row.id}
                          </TableCell>
                          <TableCell className="font-medium text-slate-900">
                            {row.partner}
                          </TableCell>
                          <TableCell className="tabular-nums">{row.items} units</TableCell>
                          <TableCell>
                            <Badge variant={row.variant} dot>
                              {row.statusLabel}
                            </Badge>
                          </TableCell>
                          <TableCell className="text-right">
                            <Button
                              size="sm"
                              variant="secondary"
                              onClick={() =>
                                toast.info(`Inspected preview row ${row.id}`)
                              }
                            >
                              Inspect
                            </Button>
                          </TableCell>
                        </TableRow>
                      ))}
                    </TableBody>
                  </Table>
                ) : (
                  <CardContent>
                    <EmptyState
                      icon={Package}
                      title="No matching preview rows"
                      description="Clear your search filter to view the sample table records."
                      action={
                        <Button
                          size="sm"
                          variant="secondary"
                          onClick={() => setSearchQuery('')}
                        >
                          Reset Filter
                        </Button>
                      }
                    />
                  </CardContent>
                )}
              </Card>
            </section>
          </>
        ) : (
          <Card>
            <CardHeader>
              <CardTitle>Architecture &amp; Folder Readiness</CardTitle>
              <CardDescription>
                Project folders and upcoming phases prepared for incremental rollout.
              </CardDescription>
            </CardHeader>
            <CardContent className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              {SYSTEM_MODULES.map((mod) => {
                const Icon = mod.icon;
                return (
                  <div
                    key={mod.name}
                    className="p-4 rounded-xl border border-slate-200 bg-slate-50/70 flex items-center justify-between gap-3"
                  >
                    <div className="flex items-center gap-3">
                      <div className="h-9 w-9 rounded-lg bg-white border border-slate-200 flex items-center justify-center text-navy-900">
                        <Icon className="h-4 w-4" />
                      </div>
                      <span className="text-sm font-medium text-slate-900">
                        {mod.name}
                      </span>
                    </div>
                    <Badge variant={mod.status === 'Implemented' ? 'success' : 'neutral'}>
                      {mod.status}
                    </Badge>
                  </div>
                );
              })}
            </CardContent>
          </Card>
        )}
      </main>

      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title="SupplyProof Modal Component"
        description="Press Escape, click outside, or use the buttons below to close."
        footer={
          <>
            <Button variant="secondary" onClick={() => setModalOpen(false)}>
              Cancel
            </Button>
            <Button
              variant="primary"
              onClick={() => {
                setModalOpen(false);
                toast.success('Modal action confirmed!');
              }}
            >
              Confirm Action
            </Button>
          </>
        }
      >
        <p className="text-sm text-slate-600 leading-relaxed">
          This reusable modal will power shipment QR previews, dispute resolution
          confirmations, and supplier acknowledgement dialogs in upcoming phases.
        </p>
      </Modal>
    </div>
  );
}
