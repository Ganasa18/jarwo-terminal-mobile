package id.jarwo.terminal

import java.util.UUID

/** Exported launcher intents are not proof that the owner tapped an action.
 * Only nonces issued to our immutable PendingIntents may answer a live hook.
 * Kept in memory: after process death a tap opens the session for review. */
object NotificationActions {
    private data class Action(val session: String, val permission: String, val decision: String)
    private val pending = linkedMapOf<String, Action>()

    @Synchronized
    fun issue(session: String, permission: String, decision: String): String {
        require(decision == "allow" || decision == "deny")
        val action = Action(session, permission, decision)
        pending.entries.removeAll { it.value == action }
        if (pending.size >= 256) pending.remove(pending.keys.first())
        val nonce = UUID.randomUUID().toString()
        pending[nonce] = action
        return nonce
    }

    @Synchronized
    fun consume(session: String, permission: String, decision: String, nonce: String?): Boolean {
        if (nonce == null || pending[nonce] != Action(session, permission, decision)) return false
        clear(permission)
        return true
    }

    @Synchronized
    fun clear(permission: String) {
        pending.entries.removeAll { it.value.permission == permission }
    }
}
