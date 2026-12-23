package chat.simplex.app

import chat.simplex.common.ChamChat
import chat.simplex.common.model.*
import kotlin.test.*

class ChamChatServersTest {
  private val smp = "smp://abcd@smp.example.org"
  private val xftp = "xftp://abcd@xftp.example.org"

  @Test
  fun addsOwnServersAndSwitchesOffPresetOperators() {
    val r = ChamChat.withOwnServers(listOf(UserOperatorServers.sampleData1), listOf(smp), listOf(xftp))
    assertEquals(false, r[0].operator?.enabled)
    assertEquals(UserOperatorServers.sampleData1.smpServers.map { it.server }, r[0].smpServers.map { it.server })
    assertNull(r[1].operator)
    assertEquals(listOf(smp to true), r[1].smpServers.map { it.server to it.enabled })
    assertEquals(listOf(xftp to true), r[1].xftpServers.map { it.server to it.enabled })
  }

  @Test
  fun doesNotAddAServerTwice() {
    val once = ChamChat.withOwnServers(listOf(), listOf(smp), listOf(xftp))
    val twice = ChamChat.withOwnServers(once, listOf(smp), listOf(xftp))
    assertEquals(1, twice.single().smpServers.size)
    assertEquals(1, twice.single().xftpServers.size)
  }

  @Test
  fun configuredAddressesAreWellFormed() {
    ChamChat.smpServers.forEach { assertTrue(it.startsWith("smp://") && "@" in it, it) }
    ChamChat.xftpServers.forEach { assertTrue(it.startsWith("xftp://") && "@" in it, it) }
    assertEquals(ChamChat.iceServers.size, chat.simplex.common.views.call.parseRTCIceServers(ChamChat.iceServers).orEmpty().size)
  }

  @Test
  fun callServersOverTlsAreAccepted() {
    val s = chat.simplex.common.views.call.parseRTCIceServer("turns:user:secret@turn.example.org:5349")
    assertEquals(listOf("turns:turn.example.org:5349"), s?.urls)
    assertEquals("user" to "secret", s?.username to s?.credential)
  }

  @Test
  fun ownConnectionLinksReachTheCoreAsSimplexLinks() {
    assertEquals("simplex:/a#key?h=smp.cham.chat", ChamChat.connectionLink("chamchat:/a#key?h=smp.cham.chat"))
    assertEquals("simplex:/invitation#/?v=2", ChamChat.connectionLink("chamchat:/invitation#/?v=2"))
    assertEquals("simplex:/g#key?h=smp.cham.chat&c=x", ChamChat.connectionLink("https://cham.chat/g#key?h=smp.cham.chat&c=x"))
    assertEquals("simplex:/i#id/key?h=smp.cham.chat", ChamChat.connectionLink("https://cham.chat/i#id/key"))
    assertEquals("simplex:/a#key?c=x&h=smp.cham.chat", ChamChat.connectionLink("https://cham.chat/a#key?c=x"))
    listOf("chamchat:/badge/code/x", "chamchat:/about", "simplex:/a#key", "https://smp.cham.chat/a#key", "https://cham.chat/", "https://cham.chat.example.org/a#key").forEach { assertEquals(it, ChamChat.connectionLink(it)) }
  }
}
