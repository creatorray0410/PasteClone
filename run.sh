#!/bin/bash
cd "$(dirname "$0")"

# Check if already built
if [ ! -f "PasteClone.app/Contents/MacOS/PasteClone" ]; then
    echo "First run: building PasteClone..."
    bash build.sh
fi

echo "Starting PasteClone..."
open PasteClone.app
