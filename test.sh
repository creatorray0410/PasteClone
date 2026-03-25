#!/bin/bash
echo "=== PasteClone Test Script ==="

# Test 1: Plain text
echo "Hello World - Test 1" | pbcopy
sleep 1

# Test 2: URL
echo "https://www.apple.com/mac" | pbcopy
sleep 1

# Test 3: Long Chinese text
echo "这是一段比较长的中文文本用来测试剪贴板管理器的文本显示效果" | pbcopy
sleep 1

# Test 4: Code snippet
printf 'function hello() { return "world"; }' | pbcopy
sleep 1

# Test 5: Another URL
echo "https://github.com" | pbcopy
sleep 1

# Test 6: Short text
echo "短文本测试" | pbcopy
sleep 4

echo "=== Checking Results ==="
python3 -c "
import json, sys
with open('$HOME/Library/Application Support/PasteClone/clipboard_history.json') as f:
    data = json.load(f)
print(f'Total items: {len(data)}')
for i, item in enumerate(data):
    content = item['content'][:50].strip()
    print(f'  {i+1}. [{item[\"type\"]:10}] {item[\"sourceAppName\"]:15} | {content}')
"
echo "=== Test Complete ==="
