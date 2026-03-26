import sys.net.Socket;
import sys.net.Host;

class Main {
	static function main() {
		var socket = new Socket();

		try {
			socket.bind(new Host("127.0.0.1"), 8082);
			socket.listen(5);

			Sys.println("=== Neko Server Debug Mode ===");
			Sys.println("Listening on: http://127.0.0.1:8082");
			Sys.println("===============================");

			while (true) {
				var client = socket.accept();
				try {
					handleRequest(client);
				} catch (e:Dynamic) {
					Sys.println("Error handling client: " + e);
					try
						client.close()
					catch (e2:Dynamic) {}
				}
			}
		} catch (e:Dynamic) {
			Sys.println("Failed to start server: " + e);
		}
	}

	static function handleRequest(client:Socket) {
		// 读取请求 - 使用 readLine 方法
		var requestLines = new Array<String>();

		try {
			// 读取请求行
			var requestLine = client.input.readLine();
			if (requestLine == null) {
				client.close();
				return;
			}
			requestLines.push(requestLine);

			// 读取请求头，直到空行
			var contentLength = 0;
			while (true) {
				var line = client.input.readLine();
				if (line == null || line == "")
					break;
				requestLines.push(line);

				// 检查 Content-Length
				if (line.toLowerCase().indexOf("content-length:") == 0) {
					var parts = line.split(":");
					if (parts.length >= 2) {
						contentLength = Std.parseInt(StringTools.trim(parts[1]));
					}
				}
			}

			// 如果有请求体，读取它
			var body = "";
			if (contentLength > 0) {
				body = client.input.readString(contentLength);
			}

			// 解析请求路径
			var path = "/";
			var parts = requestLine.split(" ");
			if (parts.length >= 2) {
				path = parts[1];
			}

			// 提取代理相关的头
			var xForwardedFor = "";
			var via = "";
			var xRealIP = "";

			for (line in requestLines) {
				var lowerLine = line.toLowerCase();
				if (lowerLine.indexOf("x-forwarded-for:") == 0) {
					xForwardedFor = line;
				} else if (lowerLine.indexOf("via:") == 0) {
					via = line;
				} else if (lowerLine.indexOf("x-real-ip:") == 0) {
					xRealIP = line;
				}
			}

			// 生成调试页面
			var html = generateDebugPage(requestLine, requestLines, xForwardedFor, via, xRealIP, path);

			// 发送响应
			client.output.writeString("HTTP/1.1 200 OK\r\n");
			client.output.writeString("Content-Type: text/html; charset=UTF-8\r\n");
			client.output.writeString("Content-Length: " + html.length + "\r\n");
			client.output.writeString("Connection: close\r\n");
			client.output.writeString("\r\n");
			client.output.writeString(html);
			client.output.flush();
			client.close();

			// 控制台输出
			var hasProxy = (xForwardedFor != "" || via != "" || xRealIP != "");
			Sys.println("[" + Date.now().toString() + "] " + path);
			if (hasProxy) {
				Sys.println("  ↳ Request came via proxy");
				if (xForwardedFor != "") {
					Sys.println("  ↳ Client IP: " + xForwardedFor.split(":")[1]);
				}
			} else {
				Sys.println("  ↳ Direct request (no proxy)");
			}
		} catch (e:Dynamic) {
			Sys.println("Error reading request: " + e);
			try
				client.close()
			catch (e2:Dynamic) {}
		}
	}

	static function generateDebugPage(requestLine:String, requestLines:Array<String>, xForwardedFor:String, via:String, xRealIP:String, path:String):String {
		var html = new StringBuf();

		var hasProxy = (xForwardedFor != "" || via != "" || xRealIP != "");

		html.add("<!DOCTYPE html>\n");
		html.add("<html>\n");
		html.add("<head>\n");
		html.add("<meta charset='UTF-8'>\n");
		html.add("<title>Neko Debug - Proxy Test</title>\n");
		html.add("<style>\n");
		html.add("body { font-family: 'Courier New', monospace; margin: 20px; background: #1e1e1e; color: #d4d4d4; }\n");
		html.add(".container { max-width: 1200px; margin: 0 auto; }\n");
		html.add("h1, h2, h3 { color: #569cd6; }\n");
		html.add(".info { background: #2d2d2d; padding: 15px; margin: 10px 0; border-left: 4px solid #569cd6; }\n");
		html.add(".proxy { border-left-color: #4ec9b0; background: #2d2d2d; }\n");
		html.add(".direct { border-left-color: #f48771; background: #2d2d2d; }\n");
		html.add("pre { background: #252526; padding: 10px; overflow-x: auto; font-size: 12px; }\n");
		html.add(".status { font-size: 18px; font-weight: bold; margin: 10px 0; }\n");
		html.add(".yes { color: #4ec9b0; }\n");
		html.add(".no { color: #f48771; }\n");
		html.add("</style>\n");
		html.add("</head>\n");
		html.add("<body>\n");
		html.add("<div class='container'>\n");

		html.add("<h1>🔍 Neko Server - Proxy Detection</h1>\n");

		// 状态卡片
		if (hasProxy) {
			html.add("<div class='status'>✅ 请求经过了代理服务器</div>\n");
			html.add("<div class='info proxy'>\n");
			html.add("<h3>代理信息：</h3>\n");
			if (xForwardedFor != "") {
				html.add("<pre>" + StringTools.htmlEscape(xForwardedFor) + "</pre>\n");
			}
			if (via != "") {
				html.add("<pre>" + StringTools.htmlEscape(via) + "</pre>\n");
			}
			if (xRealIP != "") {
				html.add("<pre>" + StringTools.htmlEscape(xRealIP) + "</pre>\n");
			}
			html.add("</div>\n");
		} else {
			html.add("<div class='status'>❌ 请求未经过代理（直接访问）</div>\n");
			html.add("<div class='info direct'>\n");
			html.add("<p>请求直接到达 Neko 服务器，没有经过 Apache 代理。</p>\n");
			html.add("</div>\n");
		}

		// 请求信息
		html.add("<div class='info'>\n");
		html.add("<h3>📨 请求信息：</h3>\n");
		html.add("<pre>");
		html.add("请求行: " + StringTools.htmlEscape(requestLine) + "\n");
		html.add("请求路径: " + StringTools.htmlEscape(path) + "\n");
		html.add("服务器端口: 8082\n");
		html.add("</pre>\n");
		html.add("</div>\n");

		// 所有请求头
		html.add("<div class='info'>\n");
		html.add("<h3>📋 完整请求头：</h3>\n");
		html.add("<pre>");
		for (line in requestLines) {
			html.add(StringTools.htmlEscape(line) + "\n");
		}
		html.add("</pre>\n");
		html.add("</div>\n");

		// 测试说明
		html.add("<div class='info'>\n");
		html.add("<h3>🧪 测试方法：</h3>\n");
		html.add("<pre>\n");
		html.add("1. 直接访问: http://localhost:8082/  (应该显示 ❌ 未经过代理)\n");
		html.add("2. 通过代理: http://localhost:8081/  (应该显示 ✅ 经过了代理)\n");
		html.add("3. 查看响应头中的 X-Forwarded-For 等字段\n");
		html.add("</pre>\n");
		html.add("</div>\n");

		html.add("</div>\n");
		html.add("</body>\n");
		html.add("</html>\n");

		return html.toString();
	}
}
