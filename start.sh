#!/bin/bash
cd "$(dirname "$0")"

if lsof -ti :8317 > /dev/null 2>&1; then
  echo "服务已在运行，先停止旧进程..."
  lsof -ti :8317 | xargs kill 2>/dev/null
  sleep 1
fi

nohup ./cli-proxy-api --no-browser > ./cli-proxy-api.log 2>&1 &
PID=$!
sleep 3

if ps -p $PID > /dev/null 2>&1; then
  echo "启动成功 PID: $PID 地址: 127.0.0.1:8317"
else
  echo "启动失败，查看日志: ./cli-proxy-api.log"
fi
