import React, { useState } from 'react';
import { Building2, Plus, Search, Edit3, Power, ArrowRight } from 'lucide-react';
import { AddaRow } from '../types';
import { apiFetch, formatPkr, formatPktDateTime } from '../api';

interface Props {
  addas: AddaRow[];
  onRefresh: () => void;
  onSelectAdda: (id: string) => void;
}

export const AddasPage: React.FC<Props> = ({ addas, onRefresh, onSelectAdda }) => {
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'inactive'>('all');
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<AddaRow | null>(null);
  const [form, setForm] = useState({ name: '', code: '', city: '', location: '', contactNumber: '', address: '' });
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');

  const filtered = addas.filter((a) => {
    const matchStatus = statusFilter === 'all' || a.status === statusFilter;
    const needle = search.trim().toLowerCase();
    const matchSearch =
      !needle ||
      [a.name, a.code, a.city, a.location, a.contactNumber].some((v) =>
        String(v || '').toLowerCase().includes(needle)
      );
    return matchStatus && matchSearch;
  });

  const openCreate = () => {
    setEditing(null);
    setForm({ name: '', code: '', city: 'Mardan', location: '', contactNumber: '', address: '' });
    setError('');
    setModalOpen(true);
  };

  const openEdit = (a: AddaRow) => {
    setEditing(a);
    setForm({
      name: a.name,
      code: a.code,
      city: a.city,
      location: a.location,
      contactNumber: a.contactNumber,
      address: a.address,
    });
    setError('');
    setModalOpen(true);
  };

  const submitForm = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    setError('');
    try {
      if (editing) {
        await apiFetch(`/super-admin/addas/${editing._id}`, {
          method: 'PUT',
          body: JSON.stringify(form),
        });
      } else {
        await apiFetch('/super-admin/addas', {
          method: 'POST',
          body: JSON.stringify(form),
        });
      }
      setModalOpen(false);
      onRefresh();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to save Adda');
    } finally {
      setSaving(false);
    }
  };

  const toggleStatus = async (a: AddaRow) => {
    await apiFetch(`/super-admin/addas/${a._id}/toggle`, { method: 'PATCH' });
    onRefresh();
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'center', gap: 12 }}>
        <div>
          <h1 className="h1-dashboard">Adda Management</h1>
          <div className="muted">Create, monitor, and govern independent regional Addas & unique codes</div>
        </div>
        <button className="btn btn-primary" onClick={openCreate}>
          <Plus size={17} /> Register New Adda
        </button>
      </div>

      <div className="card" style={{ display: 'flex', flexWrap: 'wrap', gap: 12, alignItems: 'center' }}>
        <div style={{ flex: 1, minWidth: 220, position: 'relative' }}>
          <Search size={16} style={{ position: 'absolute', left: 12, top: 12, color: 'var(--text-muted)' }} />
          <input
            className="input"
            style={{ paddingLeft: 36 }}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by Adda name, code, city or phone..."
          />
        </div>
        <select className="select" style={{ width: 160 }} value={statusFilter} onChange={(e) => setStatusFilter(e.target.value as 'all' | 'active' | 'inactive')}>
          <option value="all">All Status</option>
          <option value="active">Active Only</option>
          <option value="inactive">Inactive Only</option>
        </select>
      </div>

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Adda & Code</th>
              <th>City / Location</th>
              <th>Stands & Staff</th>
              <th>Revenue / Profit</th>
              <th>Registered</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {filtered.map((a) => (
              <tr key={a._id}>
                <td>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                    <div className="kpi-icon"><Building2 size={17} /></div>
                    <div>
                      <div style={{ fontWeight: 700 }}>{a.name}</div>
                      <span className="pill pill-gold">{a.code}</span>
                    </div>
                  </div>
                </td>
                <td>
                  <div style={{ fontWeight: 500 }}>{a.city}</div>
                  <div className="muted">{a.location || a.address || a.contactNumber}</div>
                </td>
                <td>
                  <div>{a.standsCount ?? 0} Stands • {a.vehiclesCount ?? 0} Vehicles</div>
                  <div className="muted">{a.managersCount ?? 0} Mgr • {a.monshisCount ?? 0} Monshi • {a.driversCount ?? 0} Drv</div>
                </td>
                <td>
                  <div style={{ fontWeight: 700, color: 'var(--primary)' }}>{formatPkr(a.revenuePkr)}</div>
                  <div className="muted">Net: {formatPkr(a.netProfitPkr)}</div>
                </td>
                <td className="muted">{formatPktDateTime(a.registrationDate || a.createdAt)}</td>
                <td>
                  <span className={`pill ${a.status === 'active' ? 'pill-green' : 'pill-red'}`}>
                    {a.status.toUpperCase()}
                  </span>
                </td>
                <td>
                  <div style={{ display: 'flex', gap: 6 }}>
                    <button className="btn btn-primary btn-sm" onClick={() => onSelectAdda(a._id)}>
                      Inspect <ArrowRight size={14} />
                    </button>
                    <button className="btn btn-outline btn-sm" title="Edit" onClick={() => openEdit(a)}>
                      <Edit3 size={14} />
                    </button>
                    <button className="btn btn-outline btn-sm" title="Toggle status" onClick={() => toggleStatus(a)}>
                      <Power size={14} />
                    </button>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {modalOpen && (
        <div className="modal-backdrop">
          <div className="modal-box">
            <h2 className="h2-section" style={{ marginBottom: 14 }}>
              {editing ? `Edit ${editing.name}` : 'Create New Adda'}
            </h2>
            {error && <div style={{ color: 'var(--error)', marginBottom: 10 }}>{error}</div>}
            <form onSubmit={submitForm} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <div className="form-grid-2">
                <div>
                  <label className="label">Adda Name *</label>
                  <input className="input" required value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} placeholder="e.g. Swat Mingora Adda" />
                </div>
                <div>
                  <label className="label">Adda Code (auto if empty)</label>
                  <input className="input" disabled={Boolean(editing)} value={form.code} onChange={(e) => setForm({ ...form, code: e.target.value.toUpperCase() })} placeholder="SWT-003" />
                </div>
              </div>
              <div className="form-grid-2">
                <div>
                  <label className="label">City *</label>
                  <input className="input" required value={form.city} onChange={(e) => setForm({ ...form, city: e.target.value })} />
                </div>
                <div>
                  <label className="label">Contact Number</label>
                  <input className="input" value={form.contactNumber} onChange={(e) => setForm({ ...form, contactNumber: e.target.value })} placeholder="+92-937-..." />
                </div>
              </div>
              <div>
                <label className="label">Location</label>
                <input className="input" value={form.location} onChange={(e) => setForm({ ...form, location: e.target.value })} placeholder="Bypass Road / Chowk" />
              </div>
              <div>
                <label className="label">Full Address</label>
                <input className="input" value={form.address} onChange={(e) => setForm({ ...form, address: e.target.value })} />
              </div>
              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10, marginTop: 8 }}>
                <button type="button" className="btn btn-outline" onClick={() => setModalOpen(false)}>Cancel</button>
                <button type="submit" className="btn btn-primary" disabled={saving}>{saving ? 'Saving...' : 'Save Adda'}</button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};
