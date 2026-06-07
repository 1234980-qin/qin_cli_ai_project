#!/bin/bash
if lsof -ti :8317 > /dev/null 2>&1; then
  lsof -ti :8317 | xargs kill 2>/dev/null
  sleep 1
  echo "服务已停止"
else
  echo "服务未在运行"
fi
