import React, { useState } from 'react';
import {
  Building2, CheckCircle2, Users, UserCheck, Truck, MapPin, Ticket,
  TrendingUp, Receipt, Wallet, Activity, ArrowUpRight,
} from 'lucide-react';
import { AddaRow, OverviewResponse } from '../types';
import { formatPkr, formatPktDateTime } from '../api';
import { AddaComparisonBars, RevenueExpenseChart } from '../components/Charts';

interface Props {
  data: OverviewResponse | null;
  loading: boolean;
  addas: AddaRow[];
  dateFilter: string;
  addaFilter: string;
  onDateFilter: (val: string) => void;
  onAddaFilter: (val: string) => void;
  onOpenAdda: (addaId: string) => void;
  onOpenStaffApprovals: () => void;
}

export const OverviewPage: React.FC<Props> = ({
  data,
  loading,
  addas,
  dateFilter,
  addaFilter,
  onDateFilter,
  onAddaFilter,
  onOpenAdda,
  onOpenStaffApprovals,
}) => {
  const [chartTab, setChartTab] = useState<'daily' | 'weekly' | 'monthly' | 'yearly'>('daily');

  const k = data?.kpis;
  const chartData =
    chartTab === 'daily'
      ? data?.analytics.dailyRevenue || []
      : chartTab === 'weekly'
        ? data?.analytics.weeklyRevenue || []
        : chartTab === 'monthly'
          ? data?.analytics.monthlyRevenue || []
          : data?.analytics.yearlyRevenue || [];

  const kpiCards = [
    { label: 'Total Addas', val: k?.totalAddas ?? 0, sub: `${k?.activeAddas ?? 0} Active`, icon: Building2 },
    { label: 'Total Managers', val: k?.totalManagers ?? 0, sub: 'Approved Adda Heads', icon: UserCheck },
    { label: 'Total Monshis', val: k?.totalMonshis ?? 0, sub: 'Counter & Bari Clerks', icon: Users },
    { label: 'Total Drivers', val: k?.totalDrivers ?? 0, sub: `${k?.pendingStaffApprovals ?? 0} Pending Requests`, icon: Users },
    { label: 'Registered Vehicles', val: k?.totalVehicles ?? 0, sub: `${k?.pendingVehicleApprovals ?? 0} Pending Approval`, icon: Truck },
    { label: 'Bus Stands', val: k?.totalBusStands ?? 0, sub: 'Active Stand Bays', icon: MapPin },
    { label: 'Total Bookings', val: k?.totalBookings ?? 0, sub: `${data?.analytics.bookingStats.paidBusCount ?? 0} Paid Bus`, icon: Ticket },
    { label: 'Total Revenue', val: formatPkr(k?.totalRevenuePkr), sub: 'Confirmed Paid Only', icon: TrendingUp },
    { label: 'Total Expenses', val: formatPkr(k?.totalExpensesPkr), sub: 'Approved Operational', icon: Receipt },
    { label: 'Net Profit', val: formatPkr(k?.netProfitPkr), sub: 'Revenue − Approved Exp', icon: Wallet },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
      <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between', gap: 12 }}>
        <div>
          <h1 className="h1-dashboard">Platform Overview</h1>
          <div className="muted">Multi-Adda live operational & financial governance (PKR • PKT)</div>
        </div>

        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
          <select className="select" style={{ width: 170 }} value={dateFilter} onChange={(e) => onDateFilter(e.target.value)}>
            <option value="all">All Dates</option>
            <option value="today">Today (PKT)</option>
            <option value="week">Last 7 Days</option>
            <option value="month">This Month</option>
            <option value="year">This Year</option>
          </select>

          <select className="select" style={{ width: 210 }} value={addaFilter} onChange={(e) => onAddaFilter(e.target.value)}>
            <option value="">All Addas</option>
            {addas.map((a) => (
              <option key={a._id} value={a._id}>
                {a.name} ({a.code})
              </option>
            ))}
          </select>
        </div>
      </div>

      {k && (k.pendingStaffApprovals > 0 || k.pendingVehicleApprovals > 0) && (
        <div className="card" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12, borderColor: 'var(--gold)', background: 'var(--gold-soft)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <CheckCircle2 size={20} color="#9c7221" />
            <div>
              <strong>Pending Registrations Require Verification:</strong>{' '}
              <span>
                {k.pendingStaffApprovals} staff request(s) and {k.pendingVehicleApprovals} vehicle submission(s) waiting.
              </span>
            </div>
          </div>
          <button className="btn btn-primary btn-sm" onClick={onOpenStaffApprovals}>
            Review Approvals
          </button>
        </div>
      )}

      {loading && !data ? (
        <div className="card muted">Loading platform metrics...</div>
      ) : (
        <>
          <div className="kpi-grid">
            {kpiCards.map((c) => {
              const Icon = c.icon;
              return (
                <div key={c.label} className="card card-hover">
                  <div className="kpi-top">
                    <span className="muted" style={{ fontWeight: 600 }}>{c.label}</span>
                    <div className="kpi-icon"><Icon size={18} /></div>
                  </div>
                  <div className="kpi-value">{c.val}</div>
                  <div className="muted" style={{ marginTop: 4 }}>{c.sub}</div>
                </div>
              );
            })}
          </div>

          <div className="grid-2">
            <div className="card">
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 10, marginBottom: 14 }}>
                <div>
                  <h2 className="h2-section">Revenue vs Expenses</h2>
                  <div className="muted">Confirmed paid collections against approved expenses</div>
                </div>
                <div style={{ display: 'flex', gap: 6 }}>
                  {(['daily', 'weekly', 'monthly', 'yearly'] as const).map((t) => (
                    <button
                      key={t}
                      className={`btn btn-sm ${chartTab === t ? 'btn-primary' : 'btn-outline'}`}
                      onClick={() => setChartTab(t)}
                      style={{ textTransform: 'capitalize' }}
                    >
                      {t}
                    </button>
                  ))}
                </div>
              </div>
              <RevenueExpenseChart data={chartData} />
            </div>

            <div className="card">
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 14 }}>
                <div>
                  <h2 className="h2-section">Adda-Wise Revenue Comparison</h2>
                  <div className="muted">Click an Adda below to open its full operational drilldown</div>
                </div>
              </div>
              <AddaComparisonBars rows={data?.analytics.addaComparison || []} />
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginTop: 16 }}>
                {(data?.analytics.addaComparison || []).map((a) => (
                  <button key={a.addaId} className="btn btn-outline btn-sm" onClick={() => onOpenAdda(a.addaId)}>
                    {a.name} <ArrowUpRight size={14} />
                  </button>
                ))}
              </div>
            </div>
          </div>

          <div className="grid-2">
            <div className="card">
              <h2 className="h2-section" style={{ marginBottom: 12 }}>Booking Statistics</h2>
              <div className="kpi-grid" style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(140px, 1fr))' }}>
                <div style={{ padding: 12, borderRadius: 10, background: 'var(--surface-muted)' }}>
                  <div className="muted">Paid Bus Tickets</div>
                  <div style={{ fontSize: 20, fontWeight: 700 }}>{data?.analytics.bookingStats.paidBusCount ?? 0}</div>
                </div>
                <div style={{ padding: 12, borderRadius: 10, background: 'var(--surface-muted)' }}>
                  <div className="muted">Paid Car Rentals</div>
                  <div style={{ fontSize: 20, fontWeight: 700 }}>{data?.analytics.bookingStats.paidCarCount ?? 0}</div>
                </div>
                <div style={{ padding: 12, borderRadius: 10, background: 'var(--surface-muted)' }}>
                  <div className="muted">Pending Counter</div>
                  <div style={{ fontSize: 20, fontWeight: 700, color: 'var(--warning)' }}>
                    {data?.analytics.bookingStats.pendingBusCount ?? 0}
                  </div>
                </div>
                <div style={{ padding: 12, borderRadius: 10, background: 'var(--surface-muted)' }}>
                  <div className="muted">Cancelled</div>
                  <div style={{ fontSize: 20, fontWeight: 700, color: 'var(--error)' }}>
                    {data?.analytics.bookingStats.cancelledCount ?? 0}
                  </div>
                </div>
              </div>
            </div>

            <div className="card">
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 12 }}>
                <Activity size={18} color="var(--primary)" />
                <h2 className="h2-section">Live Platform Activity</h2>
              </div>
              <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                {(data?.recentActivities || []).slice(0, 6).map((act) => (
                  <div key={act._id} style={{ display: 'flex', justifyContent: 'space-between', gap: 10, borderBottom: '1px solid var(--border)', paddingBottom: 8 }}>
                    <div>
                      <div style={{ fontWeight: 600, fontSize: 13 }}>{act.summary}</div>
                      <div className="muted">
                        {act.actorName} ({act.actorRole}) {act.adda ? `• ${act.adda.name}` : ''}
                      </div>
                    </div>
                    <span className="muted" style={{ whiteSpace: 'nowrap' }}>{formatPktDateTime(act.createdAt)}</span>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </>
      )}
    </div>
  );
};
