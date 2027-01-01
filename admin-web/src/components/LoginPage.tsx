import React, { useState } from 'react';
import { ShieldCheck, Lock, Mail, Server, LogIn, Bus } from 'lucide-react';
import { apiFetch, getApiBase, setApiBase, setToken } from '../api';
import { AuthUser } from '../types';

export const LoginPage: React.FC<{ onSuccess: (user: AuthUser) => void }> = ({ onSuccess }) => {
  const [identifier, setIdentifier] = useState('superadmin@mardanadda.pk');
  const [password, setPassword] = useState('SuperAdmin@12345');
  const [apiUrl, setApiUrl] = useState(getApiBase());
  const [showApi, setShowApi] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setApiBase(apiUrl);
    setLoading(true);
    try {
      const data = await apiFetch<{ token: string; user: AuthUser }>('/auth/login', {
        method: 'POST',
        body: JSON.stringify({ identifier: identifier.trim(), password }),
      });
      if (data.user.role !== 'super_admin' && data.user.role !== 'admin') {
        throw new Error('This Web Console is reserved for Super Admin accounts only.');
      }
      setToken(data.token);
      onSuccess(data.user);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to sign in');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div style={{ minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 24, background: 'linear-gradient(135deg, #104B35 0%, #0b2e21 60%, #176B45 100%)' }}>
      <div className="card" style={{ width: '100%', maxWidth: 440, padding: 30 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 20 }}>
          <div style={{ width: 46, height: 46, borderRadius: 12, background: 'rgba(23,107,69,0.12)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#176B45' }}>
            <Bus size={24} />
          </div>
          <div>
            <div style={{ fontSize: 20, fontWeight: 700, color: 'var(--text)' }}>MARDAN ADDA</div>
            <div className="muted">Super Admin Control Tower</div>
          </div>
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '10px 12px', borderRadius: 10, background: 'var(--gold-soft)', marginBottom: 20, fontSize: 12.5 }}>
          <ShieldCheck size={17} color="#9c7221" />
          <span>Multi-Adda Central Governance & Live Revenue Console</span>
        </div>

        {error && (
          <div style={{ padding: '10px 12px', borderRadius: 10, background: 'rgba(220,38,38,0.12)', color: 'var(--error)', marginBottom: 14, fontSize: 13, fontWeight: 500 }}>
            {error}
          </div>
        )}

        <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
          <div>
            <label className="label">Super Admin Email or Phone</label>
            <div style={{ position: 'relative' }}>
              <Mail size={16} style={{ position: 'absolute', left: 12, top: 12, color: 'var(--text-muted)' }} />
              <input
                className="input"
                style={{ paddingLeft: 36 }}
                value={identifier}
                onChange={(e) => setIdentifier(e.target.value)}
                placeholder="superadmin@mardanadda.pk"
                required
              />
            </div>
          </div>

          <div>
            <label className="label">Password</label>
            <div style={{ position: 'relative' }}>
              <Lock size={16} style={{ position: 'absolute', left: 12, top: 12, color: 'var(--text-muted)' }} />
              <input
                className="input"
                type="password"
                style={{ paddingLeft: 36 }}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••"
                required
              />
            </div>
          </div>

          <div>
            <button
              type="button"
              onClick={() => setShowApi((v) => !v)}
              style={{ background: 'none', border: 'none', color: 'var(--primary)', fontSize: 12.5, fontWeight: 600, cursor: 'pointer', padding: 0, display: 'inline-flex', alignItems: 'center', gap: 6 }}
            >
              <Server size={14} />
              {showApi ? 'Hide Server Endpoint' : 'Configure Backend API URL'}
            </button>
            {showApi && (
              <input
                className="input"
                style={{ marginTop: 8 }}
                value={apiUrl}
                onChange={(e) => setApiUrl(e.target.value)}
                placeholder="http://localhost:5000/api"
              />
            )}
          </div>

          <button className="btn btn-primary" type="submit" disabled={loading} style={{ height: 44, marginTop: 4 }}>
            <LogIn size={17} />
            {loading ? 'Signing in...' : 'Sign In to Super Admin'}
          </button>
        </form>

        <div className="muted" style={{ marginTop: 18, paddingTop: 14, borderTop: '1px solid var(--border)', fontSize: 11.5 }}>
          Demo Super Admin: <strong>superadmin@mardanadda.pk</strong> / <strong>SuperAdmin@12345</strong>
        </div>
      </div>
    </div>
  );
};
