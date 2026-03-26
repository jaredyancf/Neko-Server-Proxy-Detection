使用apache反向代理运行的neko(socket)进程

apache端口:  8081

neko端口:   8082

apache设置:

httpd.conf

```bash
Listen 8081


<VirtualHost *:8081>
        ServerName localhost
    ProxyRequests Off
    ProxyPass / http://127.0.0.1:8082/
    ProxyPassReverse / http://127.0.0.1:8082/
        ErrorLog "logs/neko-proxy-error.log"
        CustomLog "logs/neko-proxy-access.log" common
</VirtualHost>
```

然后在项目根目录运行:

```bash
haxe build.hxml
neko main.n
```
