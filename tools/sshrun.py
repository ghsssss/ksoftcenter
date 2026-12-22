# -*- coding: utf-8 -*-
"""临时助手：用密码 SSH 到路由器执行命令。用法: python tools/sshrun.py "command" """
import os
import sys
import paramiko

HOST = os.environ.get("ROUTER_HOST", "192.168.50.1")
USER = os.environ.get("ROUTER_USER", "root")
PWD = os.environ.get("ROUTER_PASS", "root")

def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "echo no-cmd"
    cli = paramiko.SSHClient()
    cli.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    cli.connect(HOST, username=USER, password=PWD, timeout=10)
    stdin, stdout, stderr = cli.exec_command(cmd, timeout=60)
    out = stdout.read().decode("utf-8", "replace")
    err = stderr.read().decode("utf-8", "replace")
    print(out)
    if err.strip():
        print("--- stderr ---")
        print(err)
    cli.close()

if __name__ == "__main__":
    main()
