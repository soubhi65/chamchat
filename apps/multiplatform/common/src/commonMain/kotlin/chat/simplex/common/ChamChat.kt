package chat.simplex.common

import chat.simplex.common.model.*
import chat.simplex.common.model.ChatController.appPrefs
import chat.simplex.common.platform.Log
import chat.simplex.common.platform.TAG
import chat.simplex.common.platform.chatModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * What makes this app ChamChat rather than SimpleX Chat: its links and its servers.
 *
 * Every profile created in the app uses only ChamChat's servers. Profiles keep the servers they were created with,
 * so a change here reaches new profiles only.
 */
object ChamChat {
  /** Message servers, as smp-server prints them: "smp://<fingerprint>@smp.example.org" (":<password>" after the fingerprint if one is set, which makes it public). */
  val smpServers: List<String> = listOf("smp://129fYRXd-nyKtz8tW3sIjjzgAey9EbtV9SPxUkAiRQc=@smp.cham.chat")

  /** File servers, as xftp-server prints them: "xftp://<fingerprint>@xftp.example.org". */
  val xftpServers: List<String> = listOf("xftp://4ZH8Blm6pHJ7zymxgexWCtE-fZ5QdBrJ6-gxNZUZqHM=@xftp.cham.chat:5443")

  /**
   * Call servers. The relay needs a password, so the build takes it from the environment variable CHAMCHAT_TURN_SERVERS:
   * "turn:<user>:<password>@turn.example.org:3478,turns:<user>:<password>@turn.example.org:5349".
   * A build without it uses SimpleX's call servers, as calls between most networks need a relay.
   */
  val iceServers: List<String> = BuildConfigCommon.CHAMCHAT_TURN_SERVERS.split(",").filter { it.isNotBlank() }.let {
    if (it.isEmpty()) it else listOf("stun:turn.cham.chat:3478") + it
  }

  /** ChamChat's own terms. The app shows SimpleX's while its servers are used, as they are the ones that apply. */
  val conditionsUrl: String? = null

  const val WEBSITE = "https://cham.chat"
  const val SOURCE_URL = "https://github.com/soubhi65/chamchat"

  private val ownConnectionLink = Regex("^(chamchat:|https?://cham\\.chat)/((a|c|g|i|contact|invitation)([/#].*)?)$", RegexOption.IGNORE_CASE)
  private val shortLink = Regex("^[acgi]/?#.+", RegexOption.IGNORE_CASE)

  /**
   * "chamchat:/a#..." and "https://cham.chat/a#..." as "simplex:/a#...", which the core reads; other links unchanged.
   * Web pages use chamchat: so that their button can't open SimpleX when both apps are installed.
   * The core would take cham.chat for a message server, and needs the server of a short link in its "h" parameter.
   */
  fun connectionLink(uri: String): String {
    val link = ownConnectionLink.find(uri)?.groupValues?.get(2) ?: return uri
    val query = link.substringAfter('?', "")
    val server = if (!shortLink.matches(link) || query.split("&").any { it.startsWith("h=") }) "" else if (query.isEmpty()) "?h=smp.cham.chat" else "&h=smp.cham.chat"
    return "simplex:/$link$server"
  }

  /** Chats need both kinds, so the app stays on the built-in servers until both are set. */
  val hasOwnServers: Boolean = smpServers.isNotEmpty() && xftpServers.isNotEmpty()

  /** The user's server lists with ChamChat's servers added and the built-in operators switched off. */
  fun withOwnServers(current: List<UserOperatorServers>, smp: List<String> = smpServers, xftp: List<String> = xftpServers): List<UserOperatorServers> {
    fun new(existing: List<UserServer>, servers: List<String>) =
      existing + servers.filter { s -> existing.none { it.server == s } }
        .map { UserServer(remoteHostId = null, serverId = null, server = it, preset = false, tested = null, enabled = true, deleted = false) }
    val own = current.firstOrNull { it.operator == null } ?: UserOperatorServers(operator = null, smpServers = listOf(), xftpServers = listOf())
    return current.filter { it.operator != null }.map { it.copy(operator = it.operator?.copy(enabled = false)) } +
        own.copy(smpServers = new(own.smpServers, smp), xftpServers = new(own.xftpServers, xftp))
  }

  /** Called for each profile created on this device. */
  suspend fun profileCreated(user: User) {
    if (iceServers.isNotEmpty() && appPrefs.webrtcIceServers.get() == null) {
      appPrefs.webrtcIceServers.set(iceServers.joinToString("\n"))
    }
    appPrefs.profilesToSetUp.set((pending() + user.userId).joinToString(","))
    // the core refuses these changes before the chat is started, which for the first profile is later
    if (chatModel.chatRunning.value == true) setUp(user)
  }

  /** Called when the chat has started, with the active profile. */
  suspend fun chatStarted(user: User) {
    if (user.userId in pending()) setUp(user)
  }

  private fun pending(): Set<Long> =
    appPrefs.profilesToSetUp.get().orEmpty().split(",").mapNotNull { it.toLongOrNull() }.toSet()

  private suspend fun setUp(user: User) {
    if (removeSimpleXContact(user) && (!hasOwnServers || setUpServers(user))) {
      appPrefs.profilesToSetUp.set((pending() - user.userId).joinToString(","))
    }
  }

  /** The core gives every new profile a contact card for SimpleX's own support, which doesn't support ChamChat. */
  fun isSimpleXContact(contact: Contact): Boolean =
    contact.isContactCard && contact.profile.displayName == "Ask SimpleX Team"

  private suspend fun removeSimpleXContact(user: User): Boolean {
    val r = ChatController.sendCmd(null, CC.ApiGetChats(user.userId))
    val chats = ((r as? API.Result)?.res as? CR.ApiChats)?.chats
    if (chats == null) {
      Log.e(TAG, "ChamChat.removeSimpleXContact: ${r.responseType} ${r.details}")
      return false
    }
    return chats.filter { (it.chatInfo as? ChatInfo.Direct)?.contact?.let(::isSimpleXContact) == true }.all { chat ->
      val d = ChatController.sendCmd(null, CC.ApiDeleteChat(ChatType.Direct, chat.chatInfo.apiId, ChatDeleteMode.Full(notify = false)))
      val deleted = (d as? API.Result)?.res is CR.ContactDeleted
      if (deleted) withContext(Dispatchers.Main) { chatModel.chatsContext.removeChat(null, chat.id) }
      else Log.e(TAG, "ChamChat.removeSimpleXContact: ${d.responseType} ${d.details}")
      deleted
    }
  }

  private suspend fun setUpServers(user: User): Boolean {
    val current = ChatController.sendCmd(null, CC.ApiGetUserServers(user.userId))
    val servers = ((current as? API.Result)?.res as? CR.UserServers)?.userServers
    if (servers == null) {
      Log.e(TAG, "ChamChat.setUpServers: ${current.responseType} ${current.details}")
      return false
    }
    val r = ChatController.sendCmd(null, CC.ApiSetUserServers(user.userId, withOwnServers(servers)))
    if (r.result !is CR.CmdOk) {
      Log.e(TAG, "ChamChat.setUpServers: ${r.responseType} ${r.details}")
      return false
    }
    ChatController.getServerOperators(null)?.let { chatModel.conditions.value = it }
    return true
  }
}
