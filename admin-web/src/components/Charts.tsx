import React from 'react';
import { ChartPoint, AddaComparisonRow } from '../types';
import { formatPkr } from '../api';

export const RevenueExpenseChart: React.FC<{
  data: ChartPoint[];
  height?: number;
}> = ({ data, height = 210 }) => {
  if (!data || data.length === 0) {
    return <div className="muted" style={{ padding: 24, textAlign: 'center' }}>No chart data in selected range</div>;
  }

  const maxVal = Math.max(1000, ...data.flatMap((d) => [d.revenue || 0, d.expenses || 0]));

  return (
    <div>
      <div style={{ display: 'flex', gap: 16, marginBottom: 12, fontSize: 12 }}>
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}>
          <span style={{ width: 10, height: 10, borderRadius: 3, background: '#176B45', display: 'inline-block' }} />
          Revenue (PKR)
        </span>
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}>
          <span style={{ width: 10, height: 10, borderRadius: 3, background: '#D6A84F', display: 'inline-block' }} />
          Approved Expenses (PKR)
        </span>
      </div>
      <div style={{ display: 'flex', alignItems: 'flex-end', gap: 8, height, paddingTop: 14, borderBottom: '1px solid var(--border)' }}>
        {data.map((item, idx) => {
          const revH = Math.max(3, Math.round(((item.revenue || 0) / maxVal) * (height - 44)));
          const expH = Math.max(2, Math.round(((item.expenses || 0) / maxVal) * (height - 44)));
          return (
            <div
              key={`${item.label}-${idx}`}
              title={`${item.label} • Revenue: ${formatPkr(item.revenue)} | Expenses: ${formatPkr(item.expenses)}`}
              style={{ flex: 1, minWidth: 16, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 6 }}
            >
              <div style={{ display: 'flex', alignItems: 'flex-end', gap: 3, height: height - 38 }}>
                <div
                  style={{
                    width: 11,
                    height: revH,
                    background: 'linear-gradient(180deg, #176B45, #104B35)',
                    borderRadius: '4px 4px 0 0',
                    transition: 'height 0.35s ease',
                  }}
                />
                <div
                  style={{
                    width: 9,
                    height: expH,
                    background: '#D6A84F',
                    borderRadius: '4px 4px 0 0',
                    transition: 'height 0.35s ease',
                  }}
                />
              </div>
              <span className="muted" style={{ fontSize: 10.5, whiteSpace: 'nowrap' }}>
                {item.label}
              </span>
            </div>
          );
        })}
      </div>
    </div>
  );
};

export const AddaComparisonBars: React.FC<{ rows: AddaComparisonRow[] }> = ({ rows }) => {
  if (!rows || rows.length === 0) {
    return <div className="muted">No Addas available</div>;
  }
  const maxRev = Math.max(1000, ...rows.map((r) => r.revenuePkr || 0));

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
      {rows.map((row) => {
        const revPct = Math.min(100, Math.round(((row.revenuePkr || 0) / maxRev) * 100));
        const expPct = Math.min(100, Math.round(((row.expensesPkr || 0) / maxRev) * 100));
        return (
          <div key={row.addaId} style={{ display: 'flex', flexDirection: 'column', gap: 5 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: 13 }}>
              <span style={{ fontWeight: 600 }}>
                {row.name} <span className="muted">({row.code})</span>
              </span>
              <span style={{ fontWeight: 700, color: 'var(--primary)' }}>
                {formatPkr(row.revenuePkr)}
              </span>
            </div>
            <div style={{ height: 9, background: 'var(--surface-muted)', borderRadius: 999, overflow: 'hidden' }}>
              <div
                style={{
                  width: `${Math.max(4, revPct)}%`,
                  height: '100%',
                  background: 'linear-gradient(90deg, #176B45, #22925e)',
                  borderRadius: 999,
                  transition: 'width 0.4s ease',
                }}
              />
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 11.5 }} className="muted">
              <span>Expenses: {formatPkr(row.expensesPkr)} ({expPct}%)</span>
              <span>Net Profit: {formatPkr(row.netProfitPkr)} • {row.bookingsCount} Bookings</span>
            </div>
          </div>
        );
      })}
    </div>
  );
};
