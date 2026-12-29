package ai.ipto

/** Blocking JVM client. Call from an IO dispatcher in coroutine applications. */
class NetworkClient(executable: String = "ipto-network") {
    private val cli = IptoNetwork(executable)

    fun me() = cli.me()
    fun profile() = cli.profile()
    fun listings() = cli.listings()
    fun requests() = cli.requests()
    fun request(id: String) = cli.request(id)
    fun responses() = cli.responses()
    fun drives() = cli.drives()
    fun offers() = cli.offers()
    fun orders() = cli.orders()
    fun draft(file: String, confirm: Boolean = false) = cli.draft(file, confirm)
    fun submit(id: String, updatedAt: String, confirm: Boolean = false) =
        cli.submit(id, updatedAt, confirm)
    fun respond(id: String, file: String, confirm: Boolean = false) =
        cli.respond(id, file, confirm)
    fun logout() = cli.logout()
}
