import React, { useEffect, useState } from 'react';
import { io, Socket } from 'socket.io-client';
import {
  LayoutDashboard, Building2, Users, MessageSquare, Activity,
  LogOut, Sun, Moon, Menu, Bus, Wifi, WifiOff, RefreshCw,
} from 'lucide-react';
import { apiFetch, getSocketBase, getToken, setToken } from './api';
import { AddaRow, AuthUser, OverviewResponse } from './types';
import { LoginPage } from './components/LoginPage';
import { OverviewPage } from './pages/OverviewPage';
import { AddasPage } from './pages/AddasPage';
import { AddaDetailPage } from './pages/AddaDetailPage';
import { StaffPage } from './pages/StaffPage';
import { ChatPage } from './pages/ChatPage';
import { ActivitiesPage } from './pages/ActivitiesPage';

type NavTab = 'overview' | 'addas' | 'staff' | 'chat' | 'activities';

export function App() {
  const [user, setUser] = useState<AuthUser | null>(null);
  const [booting, setBooting] = useState(true);
  const [tab, setTab] = useState<NavTab>('overview');
  const [selectedAddaId, setSelectedAddaId] = useState<string | null>(null);
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [dark, setDark] = useState(() => localStorage.getItem('ma_admin_dark') === 'true');

  const [overview, setOverview] = useState<OverviewResponse | null>(null);
  const [addas, setAddas] = useState<AddaRow[]>([]);
  const [dateFilter, setDateFilter] = useState('all');
  const [addaFilter, setAddaFilter] = useState('');
  const [loadingOverview, setLoadingOverview] = useState(false);
  const [socketConnected, setSocketConnected] = useState(false);
  const [onlineUserIds, setOnlineUserIds] = useState<string[]>([]);
  const [chatRefreshKey, setChatRefreshKey] = useState(0);
  const [unreadChat, setUnreadChat] = useState(0);

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', dark ? 'dark' : 'light');
    localStorage.setItem('ma_admin_dark', String(dark));
  }, [dark]);

  useEffect(() => {
    const token = getToken();
    if (!token) {
      setBooting(false);
      return;
    }
    apiFetch<{ user: AuthUser }>('/users/profile')
      .then((res) => {
        if (res.user.role === 'super_admin' || res.user.role === 'admin') {
          setUser(res.user);
        } else {
          setToken(null);
        }
      })
      .catch(() => setToken(null))
      .finally(() => setBooting(false));
  }, []);

  const loadDashboardData = async () => {
    if (!user) return;
    setLoadingOverview(true);
    try {
      const qs = new URLSearchParams();
      if (dateFilter !== 'all') qs.set('dateFilter', dateFilter);
      if (addaFilter) qs.set('addaId', addaFilter);
      const [ov, ad] = await Promise.all([
        apiFetch<OverviewResponse>(`/super-admin/overview?${qs.toString()}`),
        apiFetch<{ addas: AddaRow[] }>('/super-admin/addas'),
      ]);
      setOverview(ov);
      setAddas(ad.addas);
    } finally {
      setLoadingOverview(false);
    }
  };

  useEffect(() => {
    if (user) loadDashboardData();
  }, [user, dateFilter, addaFilter]);

  useEffect(() => {
    const token = getToken();
    if (!user || !token) return;

    const socket: Socket = io(getSocketBase(), {
      auth: { token },
      transports: ['websocket', 'polling'],
    });

    socket.on('connect', () => setSocketConnected(true));
    socket.on('disconnect', () => setSocketConnected(false));
    socket.on('presence:update', (payload: { onlineUserIds?: string[] }) => {
      if (Array.isArray(payload?.onlineUserIds)) {
        setOnlineUserIds(payload.onlineUserIds);
      }
    });

    const liveEvents = [
      'adda:created', 'adda:updated', 'staff:registered', 'staff:approved', 'staff:updated',
      'stand:created', 'stand:updated', 'vehicle:registered', 'vehicle:approved',
      'queue:assigned', 'queue:updated', 'trip:updated',
      'expense:submitted', 'expense:updated', 'booking:updated', 'revenue:updated', 'activity:new',
    ];
    for (const ev of liveEvents) {
      socket.on(ev, () => {
        loadDashboardData();
      });
    }
    socket.on('chat:message', () => {
      setChatRefreshKey((k) => k + 1);
    });

    return () => {
      socket.disconnect();
    };
  }, [user?._id]);

  if (booting) {
    return <div style={{ minHeight: '100vh', display: 'grid', placeItems: 'center' }} className="muted">Loading Mardan Adda Admin...</div>;
  }

  if (!user) {
    return <LoginPage onSuccess={setUser} />;
  }

  const pendingBadge = (overview?.kpis.pendingStaffApprovals ?? 0) + (overview?.kpis.pendingVehicleApprovals ?? 0);

  const navItems: { id: NavTab; label: string; icon: React.ComponentType<{ size?: number }>; badge?: number }[] = [
    { id: 'overview', label: 'Overview & Analytics', icon: LayoutDashboard },
    { id: 'addas', label: 'Adda Management', icon: Building2 },
    { id: 'staff', label: 'Staff & Vehicles', icon: Users, badge: pendingBadge > 0 ? pendingBadge : undefined },
    { id: 'chat', label: 'Manager Messaging', icon: MessageSquare, badge: unreadChat > 0 ? unreadChat : undefined },
    { id: 'activities', label: 'Activity Audit', icon: Activity },
  ];

  const handleNav = (id: NavTab) => {
    setTab(id);
    setSelectedAddaId(null);
    setSidebarOpen(false);
  };

  return (
    <div className="layout-shell">
      <aside className={`sidebar ${sidebarOpen ? 'open' : ''}`}>
        <div className="brand-box">
          <div className="brand-badge"><Bus size={22} /></div>
          <div>
            <div className="brand-title">MARDAN ADDA</div>
            <div className="brand-sub">Super Admin Console</div>
          </div>
        </div>

        <nav style={{ flex: 1 }}>
          {navItems.map((item) => {
            const Icon = item.icon;
            return (
              <button
                key={item.id}
                className={`nav-item ${tab === item.id ? 'active' : ''}`}
                onClick={() => handleNav(item.id)}
              >
                <span className="nav-left"><Icon size={18} /> {item.label}</span>
                {item.badge !== undefined && <span className="nav-badge">{item.badge}</span>}
              </button>
            );
          })}
        </nav>

        <div style={{ borderTop: '1px solid rgba(255,255,255,0.12)', paddingTop: 12 }}>
          <div style={{ fontSize: 12.5, fontWeight: 600, padding: '0 8px' }}>{user.fullName}</div>
          <div style={{ fontSize: 11, color: 'rgba(255,255,255,0.68)', padding: '2px 8px 10px' }}>{user.email}</div>
          <button
            className="nav-item"
            onClick={() => {
              setToken(null);
              setUser(null);
            }}
          >
            <span className="nav-left"><LogOut size={17} /> Sign Out</span>
          </button>
        </div>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <button className="btn btn-outline btn-sm mobile-menu-btn" onClick={() => setSidebarOpen((v) => !v)}>
              <Menu size={18} />
            </button>
            <div style={{ fontSize: 13, fontWeight: 600 }}>
              Platform <span className="muted">/</span>{' '}
              <span style={{ color: 'var(--primary)' }}>
                {selectedAddaId ? 'Adda Inspection' : navItems.find((n) => n.id === tab)?.label}
              </span>
            </div>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <span className={`pill ${socketConnected ? 'pill-green' : 'pill-amber'}`}>
              {socketConnected ? <Wifi size={13} /> : <WifiOff size={13} />}
              {socketConnected ? 'Live Sync' : 'Reconnecting'}
            </span>
            <button className="btn btn-outline btn-sm" onClick={loadDashboardData} title="Refresh">
              <RefreshCw size={15} />
            </button>
            <button className="btn btn-outline btn-sm" onClick={() => setDark((d) => !d)} title="Toggle theme">
              {dark ? <Sun size={15} /> : <Moon size={15} />}
            </button>
          </div>
        </header>

        <main className="page-wrap">
          {tab === 'overview' && (
            <OverviewPage
              data={overview}
              loading={loadingOverview}
              addas={addas}
              dateFilter={dateFilter}
              addaFilter={addaFilter}
              onDateFilter={setDateFilter}
              onAddaFilter={setAddaFilter}
              onOpenAdda={(id) => {
                setTab('addas');
                setSelectedAddaId(id);
              }}
              onOpenStaffApprovals={() => setTab('staff')}
            />
          )}

          {tab === 'addas' && !selectedAddaId && (
            <AddasPage addas={addas} onRefresh={loadDashboardData} onSelectAdda={setSelectedAddaId} />
          )}

          {tab === 'addas' && selectedAddaId && (
            <AddaDetailPage addaId={selectedAddaId} onBack={() => setSelectedAddaId(null)} />
          )}

          {tab === 'staff' && <StaffPage addas={addas} onChanged={loadDashboardData} />}

          {tab === 'chat' && (
            <ChatPage
              meId={user._id}
              onlineUserIds={onlineUserIds}
              refreshKey={chatRefreshKey}
              onUnreadChange={setUnreadChat}
            />
          )}

          {tab === 'activities' && <ActivitiesPage addas={addas} refreshKey={chatRefreshKey} />}
        </main>
      </div>
    </div>
  );
}

export default App;
