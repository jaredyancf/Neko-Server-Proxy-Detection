import sys.net.Socket;
import sys.net.Host;

class Main {
	static function main() {
		var socket = new Socket();
		socket.bind(new Host("127.0.0.1"), 8082);
		socket.listen(5);

		Sys.println("Server listening on http://127.0.0.1:8082");
		Sys.println("Press Ctrl+C to stop");

		while (true) {
			var client = socket.accept();
			try {
				// 读取请求头
				var requestBuffer = new StringBuf();
				while (true) {
					var byte = client.input.readByte();
					if (byte == -1)
						break;
					requestBuffer.addChar(byte);
					// 检查是否读取完 HTTP 头（遇到空行）
					var current = requestBuffer.toString();
					if (current.indexOf("\r\n\r\n") > -1 || current.indexOf("\n\n") > -1) {
						break;
					}
				}

				var request = requestBuffer.toString();

				// 简单解析请求路径
				var path = "/";
				var firstLine = request.split("\r\n")[0];
				var parts = firstLine.split(" ");
				if (parts.length >= 2) {
					path = parts[1];
				}

				// 生成响应内容
				var content = generateResponse(path);

				// 发送响应头
				client.output.writeString("HTTP/1.1 200 OK\r\n");
				client.output.writeString("Content-Type: text/html; charset=UTF-8\r\n");
				client.output.writeString("Content-Length: " + content.length + "\r\n");
				client.output.writeString("Connection: close\r\n");
				client.output.writeString("\r\n");

				// 发送响应体
				client.output.writeString(content);
				client.output.flush();
				client.close();
			} catch (e:Dynamic) {
				Sys.println("Error: " + e);
				try
					client.close()
				catch (e2:Dynamic) {}
			}
		}
	}

	static function generateResponse(path:String):String {
		var html = new StringBuf();
		html.add("<!DOCTYPE html>\n");
		html.add("<html>\n");
		html.add("<head>\n");
		html.add("<title>Neko HTTP Server</title>\n");
		html.add("<style>\n");
		html.add("body { font-family: Arial, sans-serif; margin: 40px; }\n");
		html.add("h1 { color: #333; }\n");
		html.add("</style>\n");
		html.add("</head>\n");
		html.add("<body>\n");

		// 路由处理
		switch (path) {
			case "/":
				html.add("<h1>Welcome to Neko HTTP Server</h1>\n");
				html.add("<p>Server is running on port 8082</p>\n");
				html.add("<p>Current time: " + Date.now().toString() + "</p>\n");
				html.add("<ul>\n");
				html.add("<li><a href='/time'>Check time</a></li>\n");
				html.add("<li><a href='/info'>Server info</a></li>\n");
				html.add("</ul>\n");

			case "/time":
				html.add("<h1>Current Time</h1>\n");
				html.add("<p>" + Date.now().toString() + "</p>\n");
				html.add("<p><a href='/'>Back to home</a></p>\n");

			case "/info":
				html.add("<h1>Server Information</h1>\n");
				html.add("<ul>\n");
				html.add("<li>Server: Neko HTTP Server</li>\n");
				html.add("<li>Port: 8082</li>\n");
				html.add("<li>Haxe Version: " + haxe.macro.Compiler.getDefine("haxe_version") + "</li>\n");
				html.add("<li>Request Path: " + StringTools.htmlEscape(path) + "</li>\n");
				html.add("</ul>\n");
				html.add("<p><a href='/'>Back to home</a></p>\n");

			default:
				html.add("<h1>404 Not Found</h1>\n");
				html.add("<p>The requested path '" + StringTools.htmlEscape(path) + "' was not found.</p>\n");
				html.add("<p><a href='/'>Go to home</a></p>\n");
		}

		html.add("</body>\n");
		html.add("</html>\n");

		return html.toString();
	}
}
