package com.inf23.device_connect

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL =
            "com.inf23.device_connect/device"
    }

    private var bluetoothController: BluetoothController? = null
    private var deviceChannel: MethodChannel? = null

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        val controller = BluetoothController(this)

        bluetoothController = controller

        deviceChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                controller.handle(call, result)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(
            requestCode,
            permissions,
            grantResults
        )

        bluetoothController?.onPermissionResult(requestCode)
    }

    override fun onStop() {
        bluetoothController?.stopScan()

        super.onStop()
    }

    override fun cleanUpFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        deviceChannel?.setMethodCallHandler(null)
        deviceChannel = null

        bluetoothController?.close()
        bluetoothController = null

        super.cleanUpFlutterEngine(flutterEngine)
    }
}
