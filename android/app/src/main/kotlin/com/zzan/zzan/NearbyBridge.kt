package com.zzan.zzan

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.nearby.Nearby
import com.google.android.gms.nearby.connection.*
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** No file/stream payloads, no cloud project, no automatic pairing. */
class NearbyBridge(private val activity: MainActivity, messenger: BinaryMessenger) : EventChannel.StreamHandler {
    private val client get() = Nearby.getConnectionsClient(activity)
    private val service = "com.zzan.zzan.party.v1"
    private var sink: EventChannel.EventSink? = null
    private var active = false
    private data class PendingPermission(val required: List<String>, val task: () -> Unit, val result: MethodChannel.Result)
    private var pending: PendingPermission? = null
    private val verified = mutableSetOf<String>()
    private val waiting = mutableSetOf<String>()
    private val connected = mutableSetOf<String>()
    init {
        EventChannel(messenger, "com.zzan/nearby_events").setStreamHandler(this)
        MethodChannel(messenger, "com.zzan/nearby").setMethodCallHandler { call, result ->
            val peer = call.argument<String>("peer") ?: ""
            try {
                when (call.method) {
                    "prepareLan" -> withPermissions(result, lanPermissions()) { result.success(null) }
                    "host" -> withNearbyPermissions(result) {
                        active = true
                        client.startAdvertising(call.argument<String>("name")?.take(28) ?: "ZZAN", service,
                            lifecycle, AdvertisingOptions.Builder().setStrategy(Strategy.P2P_STAR).build())
                            .addOnSuccessListener { result.success(null) }
                            .addOnFailureListener { result.error("nearby_unavailable", it.message, null) }
                    }
                    "discover" -> withNearbyPermissions(result) {
                        active = true
                        client.stopDiscovery()
                        client.startDiscovery(service, discovery, DiscoveryOptions.Builder().setStrategy(Strategy.P2P_STAR).build())
                            .addOnSuccessListener { result.success(null) }
                            .addOnFailureListener { result.error("nearby_unavailable", it.message, null) }
                    }
                    "connect" -> {
                        if (!active || peer.isBlank()) { result.error("invalid_peer", null, null); return@setMethodCallHandler }
                        client.requestConnection("ZZAN", peer, lifecycle)
                            .addOnSuccessListener { result.success(null) }
                            .addOnFailureListener { result.error("connection_failed", it.message, null) }
                    }
                    "verify" -> {
                        if (!waiting.remove(peer)) { result.error("invalid_peer", null, null); return@setMethodCallHandler }
                        if (call.argument<Boolean>("accept") == true) {
                            verified.add(peer)
                            client.acceptConnection(peer,payloads).addOnFailureListener {
                                verified.remove(peer); emit("error",peer,"connection_failed")
                            }
                        } else { verified.remove(peer); client.rejectConnection(peer) }
                        result.success(null)
                    }
                    "send" -> {
                        val data = call.argument<String>("data")?.toByteArray(Charsets.UTF_8)
                        if (!connected.contains(peer) || data == null || data.size > 18000) {
                            result.error("invalid_payload",null,null); return@setMethodCallHandler
                        }
                        client.sendPayload(peer,Payload.fromBytes(data))
                            .addOnSuccessListener { result.success(null) }
                            .addOnFailureListener { result.error("connection_failed",it.message,null) }
                    }
                    "disconnect" -> { client.disconnectFromEndpoint(peer); verified.remove(peer); waiting.remove(peer); connected.remove(peer); emit("disconnected",peer); result.success(null) }
                    "close" -> { close(); result.success(null) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) { result.error("nearby_unavailable",e.message,null) }
        }
    }
    private fun emit(type: String, peer: String, data: Any? = null) {
        activity.runOnUiThread { if(active || type=="error") sink?.success(mapOf("type" to type, "peer" to peer, "data" to data)) }
    }
    private val discovery = object : EndpointDiscoveryCallback() {
        override fun onEndpointFound(id: String, info: DiscoveredEndpointInfo) { if(active)emit("found",id,info.endpointName) }
        override fun onEndpointLost(id: String) { emit("lost",id) }
    }
    private val lifecycle = object : ConnectionLifecycleCallback() {
        override fun onConnectionInitiated(id: String, info: ConnectionInfo) {
            if(!active || waiting.size+connected.size>=14){client.rejectConnection(id);return}
            waiting.add(id)
            emit("verify",id,info.authenticationDigits)
        }
        override fun onConnectionResult(id: String, result: ConnectionResolution) {
            waiting.remove(id)
            if (result.status.isSuccess && verified.contains(id) && active) {
                connected.add(id); client.stopDiscovery(); emit("connected",id)
            } else { verified.remove(id); connected.remove(id); client.disconnectFromEndpoint(id); emit("disconnected",id) }
        }
        override fun onDisconnected(id: String) { waiting.remove(id); verified.remove(id); connected.remove(id); emit("disconnected",id) }
    }
    private val payloads = object : PayloadCallback() {
        override fun onPayloadReceived(id: String, payload: Payload) {
            if(!connected.contains(id))return
            val bytes = payload.asBytes() ?: return
            if(bytes.size<=18000)emit("packet",id,String(bytes,Charsets.UTF_8))
        }
        override fun onPayloadTransferUpdate(id: String, update: PayloadTransferUpdate) {}
    }
    private fun permissions(): List<String> {
        val required = mutableListOf<String>()
        if(Build.VERSION.SDK_INT >= 31) {
            required.addAll(listOf("android.permission.BLUETOOTH_SCAN","android.permission.BLUETOOTH_CONNECT","android.permission.BLUETOOTH_ADVERTISE"))
        }
        if(Build.VERSION.SDK_INT >= 33)required.add("android.permission.NEARBY_WIFI_DEVICES")
        else if(Build.VERSION.SDK_INT >= 29)required.addAll(listOf(Manifest.permission.ACCESS_FINE_LOCATION,Manifest.permission.ACCESS_COARSE_LOCATION))
        else required.add(Manifest.permission.ACCESS_COARSE_LOCATION)
        required.addAll(lanPermissions())
        return required
    }
    private fun lanPermissions(): List<String> =
        if(Build.VERSION.SDK_INT>=37 && activity.applicationInfo.targetSdkVersion>=37)
            listOf("android.permission.ACCESS_LOCAL_NETWORK") else emptyList()
    private fun withNearbyPermissions(result: MethodChannel.Result, task: () -> Unit) {
        if(GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(activity) != ConnectionResult.SUCCESS) {
            result.error("nearby_service_unavailable",null,null); return
        }
        withPermissions(result, permissions(), task)
    }
    private fun withPermissions(result: MethodChannel.Result, required: List<String>, task: () -> Unit) {
        val missing = required.filter { activity.checkSelfPermission(it)!=PackageManager.PERMISSION_GRANTED }
        if(missing.isEmpty()){task();return}
        if(pending!=null){result.error("permission_pending",null,null);return}
        pending=PendingPermission(required,task,result)
        try { activity.requestPermissions(missing.toTypedArray(),7841) }
        catch(e: Exception) { pending=null; result.error("permission_denied",null,null) }
    }
    fun onPermissionResult(requestCode: Int) {
        if(requestCode!=7841)return
        val p=pending ?: return
        pending=null
        if(p.required.all{activity.checkSelfPermission(it)==PackageManager.PERMISSION_GRANTED}) {
            try{p.task()}catch(e:Exception){p.result.error("nearby_unavailable",e.message,null)}
        } else p.result.error("permission_denied",null,null)
    }
    fun close() {
        active=false
        pending?.result?.error("closed",null,null); pending=null
        waiting.clear(); verified.clear(); connected.clear()
        try { client.stopAdvertising(); client.stopDiscovery(); client.stopAllEndpoints() } catch(_:Exception){}
    }
    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { sink=events }
    override fun onCancel(arguments: Any?) { close(); sink=null }
}
