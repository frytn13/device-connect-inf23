package com.inf23.device_connect

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.BluetoothSocket
import android.bluetooth.le.BluetoothLeScanner
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

@Suppress("DEPRECATION")
@SuppressLint("MissingPermission")
class BluetoothController(
    private val activity: Activity
) {

    companion object {
        private const val PERMISSION_REQUEST = 2301

        private val SPP_UUID = UUID.fromString(
            "00001101-0000-1000-8000-00805F9B34FB"
        )
    }

    private data class FoundDevice(
        val device: BluetoothDevice,
        var name: String? = null,
        var rssi: Int? = null,
        var classic: Boolean = false,
        var ble: Boolean = false
    )

    private class Connection(
        val device: BluetoothDevice,
        val transport: String
    ) {
        var connected = false
        var gatt: BluetoothGatt? = null
        var socket: BluetoothSocket? = null
    }

    private val handler = Handler(
        Looper.getMainLooper()
    )

    private val manager =
        activity.getSystemService(
            Context.BLUETOOTH_SERVICE
        ) as? BluetoothManager

    private val adapter: BluetoothAdapter?
        get() = manager?.adapter

    private val found =
        linkedMapOf<String, FoundDevice>()

    private val errors =
        mutableMapOf<String, String>()

    private val profiles =
        mutableMapOf<Int, BluetoothProfile>()

    private val requestedProfiles =
        mutableSetOf<Int>()

    private var connection: Connection? = null

    private var pendingPermission:
        MethodChannel.Result? = null

    private var scanner: BluetoothLeScanner? = null
    private var scanCallback: ScanCallback? = null
    private var scanTimeout: Runnable? = null

    private var scanStage = "idle"
    private var scanMessage = ""

    private var receiverRegistered = false
    private var closed = false

    private val profileListener =
        object : BluetoothProfile.ServiceListener {

            override fun onServiceConnected(
                profile: Int,
                proxy: BluetoothProfile
            ) {
                handler.post {
                    if (closed || !isEnabled()) {
                        runCatching {
                            adapter?.closeProfileProxy(
                                profile,
                                proxy
                            )
                        }
                    } else {
                        profiles[profile] = proxy
                    }
                }
            }

            override fun onServiceDisconnected(
                profile: Int
            ) {
                handler.post {
                    profiles.remove(profile)
                    requestedProfiles.remove(profile)
                }
            }
        }

    private val receiver = object : BroadcastReceiver() {

        override fun onReceive(
            context: Context,
            intent: Intent
        ) {
            if (closed || !hasPermissions()) return

            when (intent.action) {

                BluetoothAdapter.ACTION_STATE_CHANGED -> {
                    if (!isEnabled()) {
                        stopScan()
                        closeConnection()
                        closeProfiles()

                        found.clear()
                        errors.clear()
                    }
                }

                BluetoothDevice.ACTION_FOUND -> {
                    if (scanStage != "classic") return

                    val device = extractDevice(intent)
                        ?: return

                    val signal = intent.getShortExtra(
                        BluetoothDevice.EXTRA_RSSI,
                        Short.MIN_VALUE
                    )

                    rememberDevice(
                        device = device,
                        name = intent.getStringExtra(
                            BluetoothDevice.EXTRA_NAME
                        ),
                        rssi = if (
                            signal == Short.MIN_VALUE
                        ) null else signal.toInt(),
                        classic = true
                    )
                }

                BluetoothAdapter.ACTION_DISCOVERY_FINISHED -> {
                    if (scanStage == "classic") {
                        finishClassicScan()
                    }
                }

                BluetoothDevice.ACTION_BOND_STATE_CHANGED -> {
                    val device = extractDevice(intent)
                        ?: return

                    val current = intent.getIntExtra(
                        BluetoothDevice.EXTRA_BOND_STATE,
                        BluetoothDevice.BOND_NONE
                    )

                    val previous = intent.getIntExtra(
                        BluetoothDevice.EXTRA_PREVIOUS_BOND_STATE,
                        BluetoothDevice.BOND_NONE
                    )

                    if (
                        current == BluetoothDevice.BOND_NONE &&
                        previous == BluetoothDevice.BOND_BONDING
                    ) {
                        errors[device.address] =
                            "Pairing gagal atau dibatalkan."
                    }

                    if (
                        current == BluetoothDevice.BOND_BONDED
                    ) {
                        errors.remove(device.address)
                    }
                }
            }
        }
    }

    init {
        registerReceiver()
    }

    private fun registerReceiver() {
        val filter = IntentFilter().apply {
            addAction(
                BluetoothAdapter.ACTION_STATE_CHANGED
            )

            addAction(
                BluetoothDevice.ACTION_FOUND
            )

            addAction(
                BluetoothAdapter.ACTION_DISCOVERY_FINISHED
            )

            addAction(
                BluetoothDevice.ACTION_BOND_STATE_CHANGED
            )
        }

        if (
            Build.VERSION.SDK_INT >=
            Build.VERSION_CODES.TIRAMISU
        ) {
            activity.registerReceiver(
                receiver,
                filter,
                Context.RECEIVER_EXPORTED
            )
        } else {
            activity.registerReceiver(
                receiver,
                filter
            )
        }

        receiverRegistered = true
    }

    private fun extractDevice(
        intent: Intent
    ): BluetoothDevice? {

        return if (
            Build.VERSION.SDK_INT >=
            Build.VERSION_CODES.TIRAMISU
        ) {
            intent.getParcelableExtra(
                BluetoothDevice.EXTRA_DEVICE,
                BluetoothDevice::class.java
            )
        } else {
            intent.getParcelableExtra<BluetoothDevice>(
                BluetoothDevice.EXTRA_DEVICE
            )
        }
    }

    private fun permissions(): Array<String> {
        return if (
            Build.VERSION.SDK_INT >=
            Build.VERSION_CODES.S
        ) {
            arrayOf(
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_CONNECT
            )
        } else {
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION
            )
        }
    }

    private fun hasPermissions(): Boolean {
        return permissions().all { permission ->
            activity.checkSelfPermission(permission) ==
                PackageManager.PERMISSION_GRANTED
        }
    }

    private fun requirePermission() {
        check(hasPermissions()) {
            "Izinkan akses perangkat sekitar terlebih dahulu."
        }
    }

    private fun isEnabled(): Boolean {
        return hasPermissions() &&
            adapter?.isEnabled == true
    }

    private fun requireAdapter(): BluetoothAdapter {
        requirePermission()

        return adapter
            ?: error(
                "Bluetooth tidak tersedia pada perangkat ini."
            )
    }

    private fun requireEnabled(): BluetoothAdapter {
        val bluetooth = requireAdapter()

        check(bluetooth.isEnabled) {
            "Aktifkan Bluetooth terlebih dahulu."
        }

        return bluetooth
    }

    private fun canControlAdapterDirectly(): Boolean {
        val deviceSdk = Build.VERSION.SDK_INT
        val targetSdk =
            activity.applicationInfo.targetSdkVersion

        return deviceSdk <
            Build.VERSION_CODES.TIRAMISU ||
            targetSdk <
            Build.VERSION_CODES.TIRAMISU
    }

    private fun requestPermission(
        result: MethodChannel.Result
    ) {
        if (hasPermissions()) {
            result.success(true)
            return
        }

        if (pendingPermission != null) {
            result.error(
                "PERMISSION_PENDING",
                "Permintaan izin sedang berlangsung.",
                null
            )
            return
        }

        pendingPermission = result

        try {
            activity.requestPermissions(
                permissions(),
                PERMISSION_REQUEST
            )
        } catch (exception: Exception) {
            pendingPermission = null

            result.error(
                "PERMISSION_ERROR",
                exception.message,
                null
            )
        }
    }

    fun onPermissionResult(requestCode: Int) {
        if (requestCode != PERMISSION_REQUEST) return

        val result = pendingPermission
        pendingPermission = null

        result?.success(hasPermissions())
    }

    private fun openSettings() {
        activity.startActivity(
            Intent(Settings.ACTION_BLUETOOTH_SETTINGS)
        )
    }

    private fun openAppSettings() {
        activity.startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${activity.packageName}")
            )
        )
    }

    private fun enableBluetooth() {
        val bluetooth = requireAdapter()

        when (bluetooth.state) {
            BluetoothAdapter.STATE_ON,
            BluetoothAdapter.STATE_TURNING_ON -> return

            BluetoothAdapter.STATE_TURNING_OFF -> {
                error(
                    "Tunggu sampai Bluetooth selesai dinonaktifkan."
                )
            }
        }

        if (canControlAdapterDirectly()) {
            check(bluetooth.enable()) {
                "Android menolak permintaan aktivasi Bluetooth."
            }
        } else {
            activity.startActivity(
                Intent(
                    BluetoothAdapter.ACTION_REQUEST_ENABLE
                )
            )
        }
    }

    private fun disableBluetooth() {
        val bluetooth = requireAdapter()

        when (bluetooth.state) {
            BluetoothAdapter.STATE_OFF,
            BluetoothAdapter.STATE_TURNING_OFF -> return

            BluetoothAdapter.STATE_TURNING_ON -> {
                error(
                    "Tunggu sampai Bluetooth selesai diaktifkan."
                )
            }
        }

        stopScan()

        if (canControlAdapterDirectly()) {
            check(bluetooth.disable()) {
                "Android menolak permintaan penonaktifan Bluetooth."
            }
        } else {
            openSettings()
        }
    }

    private fun rememberDevice(
        device: BluetoothDevice,
        name: String? = null,
        rssi: Int? = null,
        classic: Boolean = false,
        ble: Boolean = false
    ) {
        val entry = found.getOrPut(
            device.address
        ) {
            FoundDevice(device)
        }

        if (!name.isNullOrBlank()) {
            entry.name = name
        }

        if (rssi != null) {
            entry.rssi = rssi
        }

        entry.classic = entry.classic || classic
        entry.ble = entry.ble || ble
    }

    private fun scheduleScanTimeout(
        delay: Long,
        action: () -> Unit
    ) {
        scanTimeout?.let(handler::removeCallbacks)

        val task = Runnable {
            if (!closed) {
                action()
            }
        }

        scanTimeout = task

        handler.postDelayed(task, delay)
    }

    private fun clearScanTimeout() {
        scanTimeout?.let(handler::removeCallbacks)
        scanTimeout = null
    }

    private fun startScan() {
        val bluetooth = requireEnabled()

        check(connection?.connected != false) {
            "Tunggu proses koneksi selesai."
        }

        stopScan()

        check(!bluetooth.isDiscovering) {
            "Pemindaian Bluetooth lain sedang berlangsung."
        }

        found.clear()
        scanMessage = ""
        scanStage = "classic"

        if (bluetooth.startDiscovery()) {
            scheduleScanTimeout(18000L) {
                finishClassicScan()
            }
        } else {
            scanMessage =
                "Classic scan tidak dapat dimulai."

            scanStage = "switching"

            startBleScan()
        }
    }

    private fun finishClassicScan() {
        if (scanStage != "classic") return

        clearScanTimeout()

        scanStage = "switching"

        runCatching {
            if (adapter?.isDiscovering == true) {
                adapter?.cancelDiscovery()
            }
        }

        scheduleScanTimeout(750L) {
            if (scanStage == "switching") {
                startBleScan()
            }
        }
    }

    private fun startBleScan() {
        if (closed || !isEnabled()) {
            stopScan()
            return
        }

        try {
            if (adapter?.isDiscovering == true) {
                scanMessage =
                    "Classic scan belum berhenti. Coba lagi."

                stopScan()
                return
            }

            val currentScanner =
                adapter?.bluetoothLeScanner

            if (currentScanner == null) {
                scanMessage =
                    "BLE scanner tidak tersedia."

                stopScan()
                return
            }

            val callback = object : ScanCallback() {

                override fun onScanResult(
                    callbackType: Int,
                    result: ScanResult
                ) {
                    handler.post {
                        if (
                            scanStage == "ble" &&
                            scanCallback === this
                        ) {
                            handleBleResult(result)
                        }
                    }
                }

                override fun onBatchScanResults(
                    results: MutableList<ScanResult>
                ) {
                    handler.post {
                        if (
                            scanStage == "ble" &&
                            scanCallback === this
                        ) {
                            results.forEach {
                                handleBleResult(it)
                            }
                        }
                    }
                }

                override fun onScanFailed(
                    errorCode: Int
                ) {
                    handler.post {
                        if (scanCallback === this) {
                            scanMessage =
                                "BLE scan gagal ($errorCode)."

                            stopScan()
                        }
                    }
                }
            }

            scanner = currentScanner
            scanCallback = callback
            scanStage = "ble"

            currentScanner.startScan(callback)

            scheduleScanTimeout(12000L) {
                stopScan()
            }

        } catch (exception: Exception) {
            scanMessage =
                exception.message ?: "BLE scan gagal."

            stopScan()
        }
    }

    private fun handleBleResult(
        result: ScanResult
    ) {
        rememberDevice(
            device = result.device,
            name = result.scanRecord?.deviceName,
            rssi = result.rssi,
            ble = true
        )
    }

    fun stopScan() {
        val previous = scanStage

        scanStage = "idle"

        clearScanTimeout()

        if (
            previous == "classic" ||
            previous == "switching"
        ) {
            runCatching {
                adapter?.cancelDiscovery()
            }
        }

        val callback = scanCallback
        val currentScanner = scanner

        scanCallback = null
        scanner = null

        if (
            callback != null &&
            currentScanner != null
        ) {
            runCatching {
                currentScanner.stopScan(callback)
            }
        }
    }

    private fun ensureProfiles() {
        val bluetooth = adapter ?: return

        if (!isEnabled()) return

        for (
            profile in listOf(
                BluetoothProfile.A2DP,
                BluetoothProfile.HEADSET
            )
        ) {
            if (requestedProfiles.add(profile)) {
                runCatching {
                    bluetooth.getProfileProxy(
                        activity,
                        profileListener,
                        profile
                    )
                }
            }
        }
    }

    private fun closeProfiles() {
        val bluetooth = adapter

        profiles.forEach { (profile, proxy) ->
            runCatching {
                bluetooth?.closeProfileProxy(
                    profile,
                    proxy
                )
            }
        }

        profiles.clear()
        requestedProfiles.clear()
    }

    private fun pair(address: String) {
        val bluetooth = requireEnabled()

        val device = bluetooth.getRemoteDevice(
            address
        )

        if (
            device.bondState ==
            BluetoothDevice.BOND_BONDED
        ) return

        check(
            device.bondState !=
                BluetoothDevice.BOND_BONDING
        ) {
            "Pairing sedang berlangsung."
        }

        stopScan()

        if (bluetooth.isDiscovering) {
            bluetooth.cancelDiscovery()
        }

        errors.remove(address)

        rememberDevice(device)

        check(device.createBond()) {
            "Permintaan pairing gagal dimulai."
        }
    }

    private fun connect(
        address: String,
        transport: String
    ) {
        val bluetooth = requireEnabled()

        check(connection == null) {
            "Putuskan koneksi aplikasi sebelumnya terlebih dahulu."
        }

        check(
            transport == "gatt" ||
            transport == "spp"
        ) {
            "Jenis koneksi tidak didukung."
        }

        stopScan()

        if (bluetooth.isDiscovering) {
            bluetooth.cancelDiscovery()
        }

        val device =
            bluetooth.getRemoteDevice(address)

        rememberDevice(device)

        errors.remove(address)

        val link = Connection(
            device,
            transport
        )

        connection = link

        try {
            if (transport == "gatt") {
                connectGatt(link)
            } else {
                connectSpp(link)
            }

            handler.postDelayed({
                if (
                    connection === link &&
                    !link.connected
                ) {
                    failConnection(
                        link,
                        "Waktu koneksi habis. Coba lagi."
                    )
                }
            }, 25000L)

        } catch (exception: Exception) {
            failConnection(
                link,
                exception.message
                    ?: "Koneksi gagal dimulai."
            )
        }
    }

    private fun connectGatt(link: Connection) {
        val callback =
            object : BluetoothGattCallback() {

                override fun onConnectionStateChange(
                    gatt: BluetoothGatt,
                    status: Int,
                    newState: Int
                ) {
                    handler.post {
                        if (connection !== link) {
                            return@post
                        }

                        if (
                            status ==
                                BluetoothGatt.GATT_SUCCESS &&
                            newState ==
                                BluetoothProfile.STATE_CONNECTED
                        ) {
                            link.connected = true

                        } else if (
                            newState ==
                                BluetoothProfile.STATE_DISCONNECTED ||
                            status !=
                                BluetoothGatt.GATT_SUCCESS
                        ) {
                            failConnection(
                                link,
                                "Koneksi GATT terputus atau gagal " +
                                    "(status $status)."
                            )
                        }
                    }
                }
            }

        link.gatt = link.device.connectGatt(
            activity,
            false,
            callback,
            BluetoothDevice.TRANSPORT_LE
        ) ?: error("GATT tidak tersedia.")
    }

    private fun connectSpp(link: Connection) {
        val socket =
            link.device.createRfcommSocketToServiceRecord(
                SPP_UUID
            )

        link.socket = socket

        Thread {
            try {
                socket.connect()

                handler.post {
                    if (connection === link) {
                        link.connected = true
                    }
                }

                val input = socket.inputStream
                val buffer = ByteArray(256)

                while (input.read(buffer) != -1) {
                    // Detect remote stream closure.
                }

                handler.post {
                    if (connection === link) {
                        failConnection(
                            link,
                            "Perangkat menutup koneksi SPP."
                        )
                    }
                }

            } catch (exception: Exception) {
                handler.post {
                    if (connection === link) {
                        failConnection(
                            link,
                            "Koneksi SPP gagal atau terputus. " +
                                "Pastikan perangkat mendukung SPP."
                        )
                    }
                }
            }
        }.apply {
            name = "DeviceConnect-SPP"
            isDaemon = true
            start()
        }
    }

    private fun failConnection(
        link: Connection,
        message: String
    ) {
        if (connection !== link) return

        errors[link.device.address] = message

        closeConnection()
    }

    private fun closeConnection() {
        val link = connection ?: return

        connection = null

        runCatching {
            link.gatt?.disconnect()
        }

        runCatching {
            link.gatt?.close()
        }

        runCatching {
            link.socket?.close()
        }

        link.connected = false
    }

    private fun disconnect(address: String) {
        val link = connection ?: return

        check(link.device.address == address) {
            "Koneksi tersebut tidak dimiliki aplikasi."
        }

        closeConnection()

        errors.remove(address)
    }

    private fun deviceType(
        device: BluetoothDevice,
        entry: FoundDevice?
    ): String {
        return when (device.type) {
            BluetoothDevice.DEVICE_TYPE_CLASSIC ->
                "Classic"

            BluetoothDevice.DEVICE_TYPE_LE ->
                "BLE"

            BluetoothDevice.DEVICE_TYPE_DUAL ->
                "Dual"

            else -> when {
                entry?.classic == true &&
                    entry.ble -> "Dual"

                entry?.ble == true -> "BLE"

                entry?.classic == true -> "Classic"

                else -> "Unknown"
            }
        }
    }

    private fun snapshot(): Map<String, Any?> {
        val bluetooth = adapter

        val granted = hasPermissions()

        val enabled = granted &&
            bluetooth?.isEnabled == true

        if (!enabled) {
            stopScan()
            closeConnection()
            closeProfiles()

            found.clear()
            errors.clear()
        }

        val state = if (
            granted && bluetooth != null
        ) {
            when (bluetooth.state) {
                BluetoothAdapter.STATE_ON -> "on"

                BluetoothAdapter.STATE_TURNING_ON ->
                    "turningOn"

                BluetoothAdapter.STATE_TURNING_OFF ->
                    "turningOff"

                else -> "off"
            }
        } else {
            "unknown"
        }

        val rows =
            mutableListOf<Map<String, Any?>>()

        if (enabled && bluetooth != null) {
            ensureProfiles()

            val devices =
                linkedMapOf<String, BluetoothDevice>()

            bluetooth.bondedDevices.forEach {
                devices[it.address] = it
            }

            found.values.forEach {
                devices[it.device.address] =
                    it.device
            }

            val systemConnected =
                mutableSetOf<String>()

            profiles.values.forEach { profile ->
                val connectedDevices = runCatching {
                    profile.connectedDevices
                }.getOrDefault(emptyList())

                connectedDevices.forEach { device ->
                    devices[device.address] = device

                    systemConnected.add(device.address)
                }
            }

            connection?.let { link ->
                devices[link.device.address] =
                    link.device
            }

            devices.values.forEach { device ->
                val address = device.address

                val entry = found[address]

                val link = connection?.takeIf {
                    it.device.address == address
                }

                val name = entry?.name
                    ?: device.name
                    ?: "Perangkat tanpa nama"

                val bond = when (device.bondState) {
                    BluetoothDevice.BOND_BONDED ->
                        "paired"

                    BluetoothDevice.BOND_BONDING ->
                        "pairing"

                    else -> "unpaired"
                }

                val linkState = when {
                    link?.connected == true ->
                        "connected"

                    link != null ->
                        "connecting"

                    else -> "idle"
                }

                rows.add(
                    mapOf(
                        "address" to address,

                        "name" to name,

                        "type" to deviceType(
                            device,
                            entry
                        ),

                        "rssi" to entry?.rssi,

                        "bond" to bond,

                        "connection" to linkState,

                        "transport" to link?.transport,

                        "systemConnected" to
                            systemConnected.contains(
                                address
                            ),

                        "error" to errors[address]
                    )
                )
            }
        }

        return mapOf(
            "supported" to (bluetooth != null),

            "permissionGranted" to granted,

            "enabled" to enabled,

            "state" to state,

            "scanStage" to scanStage,

            "scanMessage" to scanMessage,

            "devices" to rows,

            "hasAppConnection" to
                (connection != null),

            "canDisableDirectly" to
                canControlAdapterDirectly()
        )
    }

    fun handle(
        call: MethodCall,
        result: MethodChannel.Result
    ) {
        try {
            when (call.method) {
                "bluetoothSnapshot" -> {
                    result.success(snapshot())
                }

                "requestBluetoothPermission" -> {
                    requestPermission(result)
                }

                "enableBluetooth" -> {
                    enableBluetooth()
                    result.success(null)
                }

                "disableBluetooth" -> {
                    disableBluetooth()
                    result.success(null)
                }

                "startBluetoothScan" -> {
                    startScan()
                    result.success(null)
                }

                "stopBluetoothScan" -> {
                    stopScan()
                    result.success(null)
                }

                "pairBluetoothDevice" -> {
                    pair(
                        call.argument<String>("address")
                            ?: error(
                                "Alamat tidak tersedia."
                            )
                    )

                    result.success(null)
                }

                "connectBluetoothDevice" -> {
                    connect(
                        call.argument<String>("address")
                            ?: error(
                                "Alamat tidak tersedia."
                            ),

                        call.argument<String>("transport")
                            ?: error(
                                "Jenis koneksi tidak tersedia."
                            )
                    )

                    result.success(null)
                }

                "disconnectBluetoothDevice" -> {
                    disconnect(
                        call.argument<String>("address")
                            ?: error(
                                "Alamat tidak tersedia."
                            )
                    )

                    result.success(null)
                }

                "openBluetoothSettings" -> {
                    openSettings()
                    result.success(null)
                }

                "openAppSettings" -> {
                    openAppSettings()
                    result.success(null)
                }

                else -> result.notImplemented()
            }

        } catch (exception: Exception) {
            result.error(
                "BLUETOOTH_ERROR",
                exception.message
                    ?: "Operasi Bluetooth gagal.",
                null
            )
        }
    }

    fun close() {
        if (closed) return

        closed = true

        stopScan()
        closeConnection()
        closeProfiles()

        pendingPermission?.error(
            "ACTIVITY_CLOSED",
            "Halaman aplikasi sudah ditutup.",
            null
        )

        pendingPermission = null

        if (receiverRegistered) {
            runCatching {
                activity.unregisterReceiver(receiver)
            }

            receiverRegistered = false
        }

        handler.removeCallbacksAndMessages(null)
    }
}
