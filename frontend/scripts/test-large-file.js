#!/usr/bin/env node

/**
 * 大文件上传测试脚本
 * 用于测试分片上传功能和断点续传
 */

const fs = require('fs');
const path = require('path');

const TEST_FILE_SIZE = 100 * 1024 * 1024; // 100MB
const TEST_FILE_PATH = path.join(__dirname, 'test-large-file.bin');

function createTestFile(size) {
  console.log(`📝 创建 ${formatSize(size)} 测试文件...`);
  
  const buffer = Buffer.alloc(size);
  
  // 填充一些随机数据
  for (let i = 0; i < size; i += 1024) {
    buffer.write(`Test data at position ${i}\n`, i);
  }
  
  fs.writeFileSync(TEST_FILE_PATH, buffer);
  console.log(`✅ 测试文件创建完成：${TEST_FILE_PATH}`);
}

function formatSize(bytes) {
  const units = ['B', 'KB', 'MB', 'GB'];
  let unitIndex = 0;
  let size = bytes;
  
  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex++;
  }
  
  return `${size.toFixed(2)} ${units[unitIndex]}`;
}

function cleanup() {
  console.log('🧹 清理测试文件...');
  if (fs.existsSync(TEST_FILE_PATH)) {
    fs.unlinkSync(TEST_FILE_PATH);
    console.log('✅ 测试文件已删除');
  }
}

function showUsage() {
  console.log(`
大文件上传测试脚本

用法:
  node scripts/test-large-file.js [command]

命令:
  create    创建测试文件 (100MB)
  cleanup   清理测试文件
  help      显示帮助

示例:
  node scripts/test-large-file.js create
  node scripts/test-large-file.js cleanup
`);
}

// 主程序
const command = process.argv[2];

switch (command) {
  case 'create':
    createTestFile(TEST_FILE_SIZE);
    break;
  case 'cleanup':
    cleanup();
    break;
  case 'help':
  default:
    showUsage();
    break;
}
