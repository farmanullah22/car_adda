import React, { useEffect, useState } from 'react';
import { Activity, Search } from 'lucide-react';
import { apiFetch, formatPktDateTime } from '../api';
import { ActivityItem, AddaRow } from '../types';

export const ActivitiesPage: React.FC<{ addas: AddaRow[]; refreshKey: number }> = ({ addas, refreshKey }) => {
  const [activities, setActivities] = useState<ActivityItem[]>([]);
  const [addaId, setAddaId] = useState('');
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);

  const load = async () => {
    setLoading(true);
    try {
      const qs = new URLSearchParams();
      if (addaId) qs.set('addaId', addaId);
      if (search.trim()) qs.set('search', search.trim());
      const res = await apiFetch<{ activities: ActivityItem[] }>(`/super-admin/activities?${qs.toString()}`);
      setActivities(res.activities);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    load();
  }, [addaId, refreshKey]);

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <div>
        <h1 className="h1-dashboard">Platform Audit & Activity Log</h1>
        <div className="muted">Chronological trail of all operational and financial actions (PKT)</div>
      </div>

      <div className="card" style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
        <div style={{ flex: 1, minWidth: 220, position: 'relative' }}>
          <Search size={16} style={{ position: 'absolute', left: 12, top: 12, color: 'var(--text-muted)' }} />
          <input
            className="input"
            style={{ paddingLeft: 36 }}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && load()}
            placeholder="Search actor, action or summary..."
          />
        </div>
        <select className="select" style={{ width: 200 }} value={addaId} onChange={(e) => setAddaId(e.target.value)}>
          <option value="">All Addas</option>
          {addas.map((a) => (
            <option key={a._id} value={a._id}>{a.name}</option>
          ))}
        </select>
        <button className="btn btn-outline" onClick={load}>Apply</button>
      </div>

      <div className="card table-wrap">
        {loading ? (
          <div className="muted">Loading activity history...</div>
        ) : (
          <table>
            <thead>
              <tr>
                <th>Time (PKT)</th>
                <th>Actor</th>
                <th>Action</th>
                <th>Adda / Stand</th>
                <th>Summary</th>
              </tr>
            </thead>
            <tbody>
              {activities.map((a) => (
                <tr key={a._id}>
                  <td className="muted" style={{ whiteSpace: 'nowrap' }}>{formatPktDateTime(a.createdAt)}</td>
                  <td>
                    <div style={{ fontWeight: 600 }}>{a.actorName}</div>
                    <div className="muted">{a.actorRole}</div>
                  </td>
                  <td><span className="pill pill-emerald"><Activity size={12} /> {a.action}</span></td>
                  <td>{a.adda?.name || 'Platform'} {a.stand ? `• ${a.stand.name}` : ''}</td>
                  <td>{a.summary}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </div>
  );
};
