const ActivityLog = require('../models/ActivityLog');
const Notification = require('../models/Notification');
const { emitRealtime } = require('../realtime/socketServer');

/**
 * Persist an ActivityLog entry and broadcast real-time notification/activity events.
 */
async function recordActivity({
  actor = null,
  actorName = '',
  actorRole = '',
  action,
  addaId = null,
  standId = null,
  targetModel = '',
  targetId = '',
  summary,
  metadata = {},
  realtimeEvent = null,
  realtimePayload = null,
  notifyUsers = [],
  notificationTitle = '',
  notificationMessage = '',
  notificationCategory = 'system',
}) {
  try {
    const resolvedName = actorName || actor?.fullName || 'System';
    const resolvedRole = actorRole || actor?.role || 'system';
    const resolvedAdda = addaId || actor?.adda || null;
    const resolvedStand = standId || actor?.stand || null;

    const activity = await ActivityLog.create({
      actor: actor?._id || null,
      actorName: resolvedName,
      actorRole: resolvedRole,
      action,
      adda: resolvedAdda,
      stand: resolvedStand,
      targetModel,
      targetId: targetId ? String(targetId) : '',
      summary,
      metadata,
    });

    const uniqueUserIds = [...new Set((notifyUsers || []).filter(Boolean).map(String))];
    if (uniqueUserIds.length > 0 && notificationTitle && notificationMessage) {
      await Notification.insertMany(
        uniqueUserIds.map((uid) => ({
          user: uid,
          title: notificationTitle,
          message: notificationMessage,
          category: notificationCategory,
          metadata: {
            ...metadata,
            addaId: resolvedAdda ? String(resolvedAdda) : null,
            standId: resolvedStand ? String(resolvedStand) : null,
          },
        }))
      );
      emitRealtime({
        event: 'notification:new',
        payload: { title: notificationTitle, message: notificationMessage, category: notificationCategory },
        userIds: uniqueUserIds,
      });
    }

    emitRealtime({
      event: 'activity:new',
      payload: {
        _id: activity._id,
        action: activity.action,
        summary: activity.summary,
        actorName: activity.actorName,
        actorRole: activity.actorRole,
        addaId: resolvedAdda ? String(resolvedAdda) : null,
        standId: resolvedStand ? String(resolvedStand) : null,
        createdAt: activity.createdAt,
      },
      addaId: resolvedAdda ? String(resolvedAdda) : null,
      standId: resolvedStand ? String(resolvedStand) : null,
      userIds: uniqueUserIds,
    });

    if (realtimeEvent) {
      emitRealtime({
        event: realtimeEvent,
        payload: realtimePayload || metadata || {},
        addaId: resolvedAdda ? String(resolvedAdda) : null,
        standId: resolvedStand ? String(resolvedStand) : null,
        userIds: uniqueUserIds,
      });
    }

    return activity;
  } catch (err) {
    // Activity logs must never crash primary API operations
    if (process.env.NODE_ENV !== 'test') {
      console.error('[ActivityLog Error]', err.message);
    }
    return null;
  }
}

module.exports = { recordActivity };
