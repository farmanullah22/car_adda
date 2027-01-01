import React, { useEffect, useState } from 'react';
import { Check, X, Power, Search, Truck, Users } from 'lucide-react';
import { AddaRow, StaffRow, VehicleRow } from '../types';
import { apiFetch, formatPktDateTime } from '../api';

export const StaffPage: React.FC<{ addas: AddaRow[]; onChanged: () => void }> = ({ addas, onChanged }) => {
  const [tab, setTab] = useState<'staff' | 'vehicles'>('staff');
  const [staff, setStaff] = useState<StaffRow[]>([]);
  const [vehicles, setVehicles] = useState<VehicleRow[]>([]);
  const [addaId, setAddaId] = useState('');
  const [role, setRole] = useState('all');
  const [approvalFilter, setApprovalFilter] = useState('all');
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);

  const load = async () => {
    setLoading(true);
    try {
      const qs = new URLSearchParams();
      if (addaId) qs.set('addaId', addaId);
      if (role !== 'all') qs.set('role', role);
      if (approvalFilter !== 'all') qs.set('approvalStatus', approvalFilter);
      if (search.trim()) qs.set('search', search.trim());

      const [stRes, vhRes] = await Promise.all([
        apiFetch<{ staff: StaffRow[] }>(`/super-admin/staff?${qs.toString()}`),
        apiFetch<{ vehicles: VehicleRow[] }>(`/super-admin/vehicles?${addaId ? `addaId=${addaId}` : ''}`),
      ]);
      setStaff(stRes.staff);
      setVehicles(vhRes.vehicles);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    load();
  }, [addaId, role, approvalFilter]);

  const handleApproveStaff = async (id: string, approvalStatus: 'approved' | 'rejected') => {
    await apiFetch(`/super-admin/staff/${id}/approval`, {
      method: 'PATCH',
      body: JSON.stringify({ approvalStatus }),
    });
    await load();
    onChanged();
  };

  const handleToggleStaff = async (id: string) => {
    await apiFetch(`/super-admin/staff/${id}/toggle`, { method: 'PATCH' });
    await load();
    onChanged();
  };

  const handleApproveVehicle = async (id: string, approvalStatus: 'approved' | 'rejected') => {
    await apiFetch(`/super-admin/vehicles/${id}/approval`, {
      method: 'PATCH',
      body: JSON.stringify({ approvalStatus }),
    });
    await load();
    onChanged();
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'center', gap: 12 }}>
        <div>
          <h1 className="h1-dashboard">Staff & Vehicle Governance</h1>
          <div className="muted">Review registration requests, verify vehicles, and manage staff accounts across Addas</div>
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          <button className={`btn btn-sm ${tab === 'staff' ? 'btn-primary' : 'btn-outline'}`} onClick={() => setTab('staff')}>
            <Users size={15} /> Staff Accounts ({staff.length})
          </button>
          <button className={`btn btn-sm ${tab === 'vehicles' ? 'btn-primary' : 'btn-outline'}`} onClick={() => setTab('vehicles')}>
            <Truck size={15} /> Vehicle Approvals ({vehicles.filter((v) => v.approvalStatus === 'pending').length} pending)
          </button>
        </div>
      </div>

      <div className="card" style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
        <div style={{ flex: 1, minWidth: 200, position: 'relative' }}>
          <Search size={16} style={{ position: 'absolute', left: 12, top: 12, color: 'var(--text-muted)' }} />
          <input
            className="input"
            style={{ paddingLeft: 36 }}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && load()}
            placeholder="Search name, phone, vehicle..."
          />
        </div>
        <select className="select" style={{ width: 180 }} value={addaId} onChange={(e) => setAddaId(e.target.value)}>
          <option value="">All Addas</option>
          {addas.map((a) => (
            <option key={a._id} value={a._id}>{a.name}</option>
          ))}
        </select>
        {tab === 'staff' && (
          <>
            <select className="select" style={{ width: 140 }} value={role} onChange={(e) => setRole(e.target.value)}>
              <option value="all">All Roles</option>
              <option value="manager">Manager</option>
              <option value="monshi">Monshi</option>
              <option value="driver">Driver</option>
            </select>
            <select className="select" style={{ width: 150 }} value={approvalFilter} onChange={(e) => setApprovalFilter(e.target.value)}>
              <option value="all">All Status</option>
              <option value="pending">Pending</option>
              <option value="approved">Approved</option>
              <option value="rejected">Rejected</option>
            </select>
          </>
        )}
        <button className="btn btn-outline" onClick={load}>Filter</button>
      </div>

      {loading ? (
        <div className="card muted">Loading records...</div>
      ) : tab === 'staff' ? (
        <div className="card table-wrap">
          <table>
            <thead>
              <tr>
                <th>Staff Member</th>
                <th>Role</th>
                <th>Adda & Stand</th>
                <th>Registered</th>
                <th>Approval</th>
                <th>Active</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {staff.map((u) => (
                <tr key={u._id}>
                  <td>
                    <div style={{ fontWeight: 700 }}>{u.fullName}</div>
                    <div className="muted">{u.email} • {u.phone}</div>
                    {u.assignedVehicle && <div className="muted">Vehicle: {u.assignedVehicle}</div>}
                  </td>
                  <td><span className="pill pill-emerald" style={{ textTransform: 'capitalize' }}>{u.role}</span></td>
                  <td>
                    <div>{u.adda?.name || 'Unassigned'}</div>
                    <div className="muted">{u.stand?.name || (u.role === 'manager' ? 'Adda-Wide' : 'No Stand')}</div>
                  </td>
                  <td className="muted">{formatPktDateTime(u.createdAt)}</td>
                  <td>
                    <span className={`pill ${u.approvalStatus === 'approved' ? 'pill-green' : u.approvalStatus === 'pending' ? 'pill-amber' : 'pill-red'}`}>
                      {u.approvalStatus.toUpperCase()}
                    </span>
                  </td>
                  <td>
                    <span className={`pill ${u.isActive ? 'pill-green' : 'pill-red'}`}>{u.isActive ? 'Active' : 'Inactive'}</span>
                  </td>
                  <td>
                    <div style={{ display: 'flex', gap: 6 }}>
                      {u.approvalStatus === 'pending' && (
                        <>
                          <button className="btn btn-success btn-sm" onClick={() => handleApproveStaff(u._id, 'approved')}>
                            <Check size={14} /> Approve
                          </button>
                          <button className="btn btn-danger btn-sm" onClick={() => handleApproveStaff(u._id, 'rejected')}>
                            <X size={14} /> Reject
                          </button>
                        </>
                      )}
                      <button className="btn btn-outline btn-sm" onClick={() => handleToggleStaff(u._id)}>
                        <Power size={14} />
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : (
        <div className="card table-wrap">
          <table>
            <thead>
              <tr>
                <th>Vehicle & Plate</th>
                <th>Category & Capacity</th>
                <th>Driver</th>
                <th>Adda & Stand</th>
                <th>Status</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {vehicles.map((v) => (
                <tr key={v._id}>
                  <td>
                    <div style={{ fontWeight: 700 }}>{v.name}</div>
                    <div className="muted">{v.registrationNumber} {v.vehicleModel ? `• ${v.vehicleModel}` : ''}</div>
                  </td>
                  <td>{v.busType} • {v.totalSeats} seats</td>
                  <td>{v.ownerDriver ? `${v.ownerDriver.fullName} (${v.ownerDriver.phone})` : 'Adda Fleet'}</td>
                  <td>{v.adda?.name || '—'} • {v.stand?.name || '—'}</td>
                  <td>
                    <span className={`pill ${v.approvalStatus === 'approved' ? 'pill-green' : v.approvalStatus === 'pending' ? 'pill-amber' : 'pill-red'}`}>
                      {v.approvalStatus.toUpperCase()}
                    </span>
                  </td>
                  <td>
                    {v.approvalStatus === 'pending' && (
                      <div style={{ display: 'flex', gap: 6 }}>
                        <button className="btn btn-success btn-sm" onClick={() => handleApproveVehicle(v._id, 'approved')}>
                          <Check size={14} /> Approve
                        </button>
                        <button className="btn btn-danger btn-sm" onClick={() => handleApproveVehicle(v._id, 'rejected')}>
                          <X size={14} /> Reject
                        </button>
                      </div>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
};
