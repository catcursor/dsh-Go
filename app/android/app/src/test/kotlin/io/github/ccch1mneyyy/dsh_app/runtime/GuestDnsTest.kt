package io.github.ccch1mneyyy.dsh_app.runtime

import java.net.InetAddress
import org.junit.Assert.*
import org.junit.Test

class GuestDnsTest {
    private fun pick(vararg addresses: String) = GuestSetup.pickDns(addresses.map(InetAddress::getByName))

    @Test fun fallsBackToLoopbackWhenNoPrivateResolversExist() {
        assertEquals(listOf("127.0.0.1"), pick())
        assertEquals(listOf("127.0.0.1"), pick("1.1.1.1", "2001:4860:4860::8888"))
        assertEquals(listOf("192.168.1.1", "100.64.10.10"), pick("1.1.1.1", "192.168.1.1", "100.64.10.10"))
    }

    @Test fun capsNetworkDnsAtTwoAndKeepsIpv4First() {
        assertEquals(listOf("10.0.0.1", "192.168.1.1"), pick("10.0.0.1", "192.168.1.1", "172.16.1.1"))
        val v6 = InetAddress.getByName("fd00::1234").hostAddress
        assertEquals(listOf("10.0.0.1", v6), pick("fd00::1234", "10.0.0.1"))
    }

    @Test fun excludesLinkLocalAndDuplicates() {
        assertEquals(listOf("10.0.0.1"), pick("fe80::1", "169.254.1.1", "10.0.0.1", "10.0.0.1"))
    }
}
