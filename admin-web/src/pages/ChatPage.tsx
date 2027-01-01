import React, { useEffect, useRef, useState } from 'react';
import { Send, MessageSquare, RefreshCw } from 'lucide-react';
import { apiFetch, formatPktDateTime } from '../api';
import { ChatContact, ChatMsg } from '../types';

export const ChatPage: React.FC<{
  meId: string;
  onlineUserIds: string[];
  refreshKey: number;
  onUnreadChange: (count: number) => void;
}> = ({ meId, onlineUserIds, refreshKey, onUnreadChange }) => {
  const [contacts, setContacts] = useState<ChatContact[]>([]);
  const [selected, setSelected] = useState<ChatContact | null>(null);
  const [messages, setMessages] = useState<ChatMsg[]>([]);
  const [text, setText] = useState('');
  const [sending, setSending] = useState(false);
  const endRef = useRef<HTMLDivElement | null>(null);

  const loadContacts = async () => {
    const res = await apiFetch<{ contacts: ChatContact[] }>('/super-admin/chats/managers');
    setContacts(res.contacts);
    onUnreadChange(res.contacts.reduce((s, c) => s + (c.unreadCount || 0), 0));
    if (!selected && res.contacts.length > 0) {
      setSelected(res.contacts[0]);
    }
  };

  const loadMessages = async (peerId: string) => {
    const res = await apiFetch<{ messages: ChatMsg[] }>(`/management/chats/${peerId}`);
    setMessages(res.messages);
    setTimeout(() => endRef.current?.scrollIntoView({ behavior: 'smooth' }), 60);
    await loadContacts();
  };

  useEffect(() => {
    loadContacts();
  }, [refreshKey]);

  useEffect(() => {
    if (selected) {
      apiFetch<{ messages: ChatMsg[] }>(`/management/chats/${selected._id}`).then((res) => {
        setMessages(res.messages);
        setTimeout(() => endRef.current?.scrollIntoView({ behavior: 'smooth' }), 60);
      });
    }
  }, [selected?._id, refreshKey]);

  const sendMessage = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selected || !text.trim() || sending) return;
    setSending(true);
    try {
      await apiFetch(`/management/chats/${selected._id}`, {
        method: 'POST',
        body: JSON.stringify({ text: text.trim() }),
      });
      setText('');
      await loadMessages(selected._id);
    } finally {
      setSending(false);
    }
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <div>
          <h1 className="h1-dashboard">Manager Direct Messaging</h1>
          <div className="muted">Live Super Admin ↔ Adda Manager coordination</div>
        </div>
        <button className="btn btn-outline btn-sm" onClick={() => selected && loadMessages(selected._id)}>
          <RefreshCw size={14} /> Refresh
        </button>
      </div>

      <div className="card" style={{ padding: 0, display: 'grid', gridTemplateColumns: '300px 1fr', minHeight: 540, overflow: 'hidden' }}>
        <div style={{ borderRight: '1px solid var(--border)', overflowY: 'auto' }}>
          <div style={{ padding: '14px 16px', fontWeight: 700, borderBottom: '1px solid var(--border)' }}>
            Adda Managers ({contacts.length})
          </div>
          {contacts.map((c) => {
            const isOnline = onlineUserIds.includes(c._id) || c.online;
            const active = selected?._id === c._id;
            return (
              <div
                key={c._id}
                onClick={() => setSelected(c)}
                style={{
                  padding: '12px 16px',
                  cursor: 'pointer',
                  borderBottom: '1px solid var(--border)',
                  background: active ? 'var(--primary-soft)' : 'transparent',
                }}
              >
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8, fontWeight: 700 }}>
                    <span style={{ width: 8, height: 8, borderRadius: '50%', background: isOnline ? 'var(--success)' : 'var(--text-muted)' }} />
                    {c.fullName}
                  </div>
                  {c.unreadCount > 0 && <span className="pill pill-emerald">{c.unreadCount}</span>}
                </div>
                <div className="muted" style={{ marginTop: 2 }}>
                  {c.adda ? `${c.adda.name} (${c.adda.code})` : c.phone}
                </div>
                {c.lastMessage && (
                  <div className="muted" style={{ marginTop: 4, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                    {c.lastMessage}
                  </div>
                )}
              </div>
            );
          })}
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', height: 540 }}>
          {selected ? (
            <>
              <div style={{ padding: '14px 18px', borderBottom: '1px solid var(--border)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <div>
                  <div style={{ fontWeight: 700 }}>{selected.fullName}</div>
                  <div className="muted">{selected.adda?.name || 'Adda Manager'} • {selected.phone}</div>
                </div>
                <span className={`pill ${onlineUserIds.includes(selected._id) || selected.online ? 'pill-green' : 'pill-gold'}`}>
                  {onlineUserIds.includes(selected._id) || selected.online ? 'Online' : 'Offline'}
                </span>
              </div>

              <div style={{ flex: 1, padding: 18, overflowY: 'auto', display: 'flex', flexDirection: 'column', gap: 10, background: 'var(--bg)' }}>
                {messages.length === 0 ? (
                  <div className="muted" style={{ margin: 'auto', textAlign: 'center' }}>
                    <MessageSquare size={28} style={{ opacity: 0.4, marginBottom: 6 }} />
                    <div>No messages yet. Start the conversation below.</div>
                  </div>
                ) : (
                  messages.map((m) => {
                    const isMine = m.sender === meId;
                    return (
                      <div key={m._id} style={{ alignSelf: isMine ? 'flex-end' : 'flex-start', maxWidth: '72%' }}>
                        <div
                          style={{
                            padding: '10px 14px',
                            borderRadius: 12,
                            background: isMine ? 'var(--primary)' : 'var(--surface)',
                            color: isMine ? '#fff' : 'var(--text)',
                            border: isMine ? 'none' : '1px solid var(--border)',
                          }}
                        >
                          <div>{m.text}</div>
                          <div style={{ fontSize: 10.5, opacity: 0.72, marginTop: 4 }}>
                            {formatPktDateTime(m.createdAt)}
                          </div>
                        </div>
                      </div>
                    );
                  })
                )}
                <div ref={endRef} />
              </div>

              <form onSubmit={sendMessage} style={{ padding: 12, borderTop: '1px solid var(--border)', display: 'flex', gap: 10 }}>
                <input
                  className="input"
                  value={text}
                  onChange={(e) => setText(e.target.value)}
                  placeholder={`Message ${selected.fullName}...`}
                />
                <button className="btn btn-primary" type="submit" disabled={sending}>
                  <Send size={15} /> Send
                </button>
              </form>
            </>
          ) : (
            <div className="muted" style={{ margin: 'auto' }}>Select an Adda Manager to chat</div>
          )}
        </div>
      </div>
    </div>
  );
};
