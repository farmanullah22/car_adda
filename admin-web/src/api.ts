const DEFAULT_API = 'http://localhost:5000/api';

export function getApiBase(): string {
  return localStorage.getItem('ma_admin_api') || DEFAULT_API;
}

export function setApiBase(url: string) {
  localStorage.setItem('ma_admin_api', url.trim().replace(/\/+$/, ''));
}

export function getSocketBase(): string {
  return getApiBase().replace(/\/api$/, '');
}

export function getToken(): string | null {
  return localStorage.getItem('ma_admin_token');
}

export function setToken(token: string | null) {
  if (token) localStorage.setItem('ma_admin_token', token);
  else localStorage.removeItem('ma_admin_token');
}

export function formatPkr(amount: number | undefined | null): string {
  const num = Number(amount || 0);
  return `PKR ${num.toLocaleString('en-PK')}`;
}

export function formatPktDateTime(iso: string | undefined | null): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleString('en-PK', {
    timeZone: 'Asia/Karachi',
    year: 'numeric',
    month: 'short',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export async function apiFetch<T = unknown>(
  path: string,
  options: RequestInit = {}
): Promise<T> {
  const token = getToken();
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    Accept: 'application/json',
    ...(options.headers as Record<string, string> | undefined),
  };
  if (token) headers.Authorization = `Bearer ${token}`;

  const res = await fetch(`${getApiBase()}${path}`, {
    ...options,
    headers,
  });

  const json = await res.json().catch(() => ({}));
  if (!res.ok || json.success === false) {
    const msg = json?.error?.message || `Request failed (${res.status})`;
    throw new Error(msg);
  }
  return json.data as T;
}
