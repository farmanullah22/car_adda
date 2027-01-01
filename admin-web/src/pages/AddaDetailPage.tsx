import React, { useEffect, useState } from 'react';
import { ArrowLeft, MapPin, Truck, Users, Wallet, TrendingUp, Receipt } from 'lucide-react';
import { apiFetch, formatPkr, formatPktDateTime } from '../api';
import { ActivityItem, AddaRow, ChartPoint, StaffRow, StandRow, VehicleRow } from '../types';
import { RevenueExpenseChart } from '../components/Charts';

interface AddaDetailsPayload {
  adda: AddaRow;
  managers: StaffRow[];
  monshis: StaffRow[];
  drivers: StaffRow[];
  stands: StandRow[];
  vehicles: { buses: VehicleRow[] };
  financials: { totalBookings: number; totalRevenuePkr: number; totalExpensesPkr: number; netProfitPkr: number };
  reports: { dailyRevenue: ChartPoint[]; monthlyRevenue: ChartPoint[] };
  recentActivities: ActivityItem[];
}

export const AddaDetailPage: React.FC<{ addaId: string; onBack: () => void }> = ({ addaId, onBack }) => {
  const [data, setData] = useState<AddaDetailsPayload | null>(null);
  const [standDetail, setStandDetail] = useState<{
    stand: StandRow;
    monshis: StaffRow[];
    drivers: StaffRow[];
    vehicles: VehicleRow[];
    financials: { revenuePkr: number; expensesPkr: number; netProfitPkr: number; bookingsCount: number };
    recentActivities: ActivityItem[];
  } | null>(null);
  const [reportTab, setReportTab] = useState<'daily' | 'monthly'>('daily');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    setStandDetail(null);
    setLoading(true);
    apiFetch<AddaDetailsPayload>(`/super-admin/addas/${addaId}`)
      .then(setData)
      .finally(() => setLoading(false));
  }, [addaId]);

  const openStand = async (standId: string) => {
    const res = await apiFetch<typeof standDetail>(`/super-admin/addas/${addaId}/stands/${standId}`);
    setStandDetail(res);
  };

  if (loading) return <div className="card muted">Loading Adda details...</div>;
  if (!data) return <div className="card">Adda not found.</div>;

  if (standDetail) {
    return (
      <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
          <button className="btn btn-outline btn-sm" onClick={() => setStandDetail(null)}>
            <ArrowLeft size={15} /> Back to {data.adda.name}
          </button>
          <div>
            <h1 className="h1-dashboard">{standDetail.stand.name}</h1>
            <div className="muted">Stand Code: {standDetail.stand.code} • {standDetail.stand.location}</div>
          </div>
        </div>

        <div className="kpi-grid">
          <div className="card"><div className="muted">Stand Revenue</div><div className="kpi-value">{formatPkr(standDetail.financials.revenuePkr)}</div></div>
          <div className="card"><div className="muted">Approved Expenses</div><div className="kpi-value">{formatPkr(standDetail.financials.expensesPkr)}</div></div>
          <div className="card"><div className="muted">Net Profit</div><div className="kpi-value">{formatPkr(standDetail.financials.netProfitPkr)}</div></div>
          <div className="card"><div className="muted">Bookings</div><div className="kpi-value">{standDetail.financials.bookingsCount}</div></div>
        </div>

        <div className="grid-2">
          <div className="card">
            <h2 className="h2-section" style={{ marginBottom: 10 }}>Assigned Monshis ({standDetail.monshis.length}) & Drivers ({standDetail.drivers.length})</h2>
            {[...standDetail.monshis, ...standDetail.drivers].map((u) => (
              <div key={u._id} style={{ padding: '8px 0', borderBottom: '1px solid var(--border)', display: 'flex', justifyContent: 'space-between' }}>
                <div><strong>{u.fullName}</strong> <span className="muted">({u.phone})</span></div>
                <span className="pill pill-emerald">{u.role}</span>
              </div>
            ))}
          </div>
          <div className="card">
            <h2 className="h2-section" style={{ marginBottom: 10 }}>Vehicles ({standDetail.vehicles.length})</h2>
            {standDetail.vehicles.map((v) => (
              <div key={v._id} style={{ padding: '8px 0', borderBottom: '1px solid var(--border)', display: 'flex', justifyContent: 'space-between' }}>
                <div><strong>{v.name}</strong> <span className="muted">({v.registrationNumber})</span></div>
                <span className="pill pill-gold">{v.busType}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    );
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 12 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
          <button className="btn btn-outline btn-sm" onClick={onBack}><ArrowLeft size={15} /> All Addas</button>
          <div>
            <h1 className="h1-dashboard">{data.adda.name}</h1>
            <div className="muted">{data.adda.code} • {data.adda.city} • {data.adda.address || data.adda.location} • {data.adda.contactNumber}</div>
          </div>
        </div>
        <span className={`pill ${data.adda.status === 'active' ? 'pill-green' : 'pill-red'}`}>{data.adda.status.toUpperCase()}</span>
      </div>

      <div className="kpi-grid">
        <div className="card"><div className="kpi-top"><span className="muted">Total Bookings</span><Users size={16} /></div><div className="kpi-value">{data.financials.totalBookings}</div></div>
        <div className="card"><div className="kpi-top"><span className="muted">Total Revenue</span><TrendingUp size={16} /></div><div className="kpi-value">{formatPkr(data.financials.totalRevenuePkr)}</div></div>
        <div className="card"><div className="kpi-top"><span className="muted">Total Expenses</span><Receipt size={16} /></div><div className="kpi-value">{formatPkr(data.financials.totalExpensesPkr)}</div></div>
        <div className="card"><div className="kpi-top"><span className="muted">Net Profit</span><Wallet size={16} /></div><div className="kpi-value">{formatPkr(data.financials.netProfitPkr)}</div></div>
      </div>

      <div className="card">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
          <h2 className="h2-section">Bus Stands ({data.stands.length})</h2>
          <span className="muted">Click any stand to inspect stand-level operations & finance</span>
        </div>
        <div className="kpi-grid">
          {data.stands.map((st) => (
            <div key={st._id} className="card card-hover" style={{ cursor: 'pointer', background: 'var(--surface-muted)' }} onClick={() => openStand(st._id)}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <strong>{st.name}</strong>
                <span className="pill pill-emerald">{st.code}</span>
              </div>
              <div className="muted" style={{ marginTop: 4 }}><MapPin size={12} /> {st.location}</div>
              <div style={{ marginTop: 10, fontWeight: 700, color: 'var(--primary)' }}>{formatPkr(st.revenuePkr)}</div>
              <div className="muted">{st.monshisCount} Monshi • {st.driversCount} Drivers • {st.vehiclesCount} Vehicles</div>
            </div>
          ))}
        </div>
      </div>

      <div className="grid-2">
        <div className="card">
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
            <h2 className="h2-section">Daily & Monthly Financial Reports</h2>
            <div style={{ display: 'flex', gap: 6 }}>
              <button className={`btn btn-sm ${reportTab === 'daily' ? 'btn-primary' : 'btn-outline'}`} onClick={() => setReportTab('daily')}>Daily</button>
              <button className={`btn btn-sm ${reportTab === 'monthly' ? 'btn-primary' : 'btn-outline'}`} onClick={() => setReportTab('monthly')}>Monthly</button>
            </div>
          </div>
          <RevenueExpenseChart data={reportTab === 'daily' ? data.reports.dailyRevenue : data.reports.monthlyRevenue} />
        </div>

        <div className="card">
          <h2 className="h2-section" style={{ marginBottom: 12 }}>Staff Directory (Managers: {data.managers.length}, Monshis: {data.monshis.length}, Drivers: {data.drivers.length})</h2>
          <div style={{ maxHeight: 260, overflowY: 'auto' }}>
            {[...data.managers, ...data.monshis, ...data.drivers].map((u) => (
              <div key={u._id} style={{ padding: '8px 0', borderBottom: '1px solid var(--border)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <div>
                  <div style={{ fontWeight: 600 }}>{u.fullName}</div>
                  <div className="muted">{u.phone} {u.stand ? `• ${u.stand.name}` : ''}</div>
                </div>
                <span className="pill pill-emerald">{u.role}</span>
              </div>
            ))}
          </div>
        </div>
      </div>

      <div className="grid-2">
        <div className="card">
          <h2 className="h2-section" style={{ marginBottom: 12 }}><Truck size={16} /> Registered Vehicles ({data.vehicles.buses.length})</h2>
          {data.vehicles.buses.map((v) => (
            <div key={v._id} style={{ padding: '8px 0', borderBottom: '1px solid var(--border)', display: 'flex', justifyContent: 'space-between' }}>
              <div><strong>{v.name}</strong> <span className="muted">({v.registrationNumber}) • {v.totalSeats} seats</span></div>
              <span className={`pill ${v.approvalStatus === 'approved' ? 'pill-green' : 'pill-amber'}`}>{v.approvalStatus}</span>
            </div>
          ))}
        </div>
        <div className="card">
          <h2 className="h2-section" style={{ marginBottom: 12 }}>Recent Adda Activities</h2>
          {data.recentActivities.map((a) => (
            <div key={a._id} style={{ padding: '8px 0', borderBottom: '1px solid var(--border)' }}>
              <div style={{ fontWeight: 600, fontSize: 13 }}>{a.summary}</div>
              <div className="muted">{a.actorName} • {formatPktDateTime(a.createdAt)}</div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
};
