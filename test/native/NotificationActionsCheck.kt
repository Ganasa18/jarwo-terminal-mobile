package id.jarwo.terminal

fun main() {
    val token = NotificationActions.issue("s", "p", "allow")
    check(!NotificationActions.consume("s", "p", "allow", "forged"))
    check(!NotificationActions.consume("other", "p", "allow", token))
    check(NotificationActions.consume("s", "p", "allow", token))
    check(!NotificationActions.consume("s", "p", "allow", token))
    val reject = NotificationActions.issue("s", "p2", "deny")
    val approve = NotificationActions.issue("s", "p2", "allow")
    check(reject != approve)
    NotificationActions.clear("p2")
    check(!NotificationActions.consume("s", "p2", "deny", reject))
    check(!NotificationActions.consume("s", "p2", "allow", approve))
    println("PASS: notification actions require an exact, one-shot nonce")
}
