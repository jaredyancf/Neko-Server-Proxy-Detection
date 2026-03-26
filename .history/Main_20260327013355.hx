import sys.net.Socket;
import sys.net.Host;

class TestProxy {
	static function main() {
		Sys.println("=== Testing Proxy Configuration ===\n");

		// 测试直接访问
		Sys.println("1. Testing direct access (8080)...");
		testAccess(8080);

		Sys.println("\n2. Testing via proxy (8081)...");
		testAccess(8081);

		Sys.println("\n=== Test Complete ===");
	}

	static function testAccess(port:Int) {
		var socket = new Socket();
		try {
			socket.connect(new Host("127.0.0.1"), port);

			// 发送简单的 GET 请求
			var request = "GET / HTTP/1.1\r\n";
			request += "Host: localhost\r\n";
			request += "Connection: close\r\n\r\n";

			socket.output.writeString(request);
			socket.output.flush();

			// 读取响应头
			var buffer = new StringBuf();
			while (true) {
				if (socket.input.available() > 0) {
					var byte = socket.input.readByte();
					if (byte == -1)
						break;
					buffer.addChar(byte);
					var current = buffer.toString();
					if (current.indexOf("\r\n\r\n") > -1) {
						break;
					}
				}
			}

			var response = buffer.toString();
			var lines = response.split("\r\n");

			var hasProxy = false;
			for (line in lines) {
				if (line.indexOf("X-Forwarded-For:") == 0 || line.indexOf("Via:") == 0 || line.indexOf("X-Via:") == 0) {
					hasProxy = true;
				}
			}

			if (hasProxy) {
				Sys.println("  ✅ Port " + port + " - Request goes through proxy");
			} else {
				Sys.println("  ❌ Port " + port + " - Direct access (no proxy)");
			}

			socket.close();
		} catch (e:Dynamic) {
			Sys.println("  ⚠️  Port " + port + " - Connection failed: " + e);
		}
	}
}
