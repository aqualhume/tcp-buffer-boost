#!/bin/bash
# Build script for TCP Buffer Boost Magisk Module

set -e

# Get version from module.prop
VERSION=$(grep '^version=' module/module.prop | cut -d'=' -f2)
MODULE_NAME="TCP_Buffer_Boost_${VERSION}"

echo "========================================"
echo "  Building: $MODULE_NAME"
echo "========================================"

# Clean previous builds
rm -f *.zip

# Create ZIP with proper structure
cd module
zip -r "../${MODULE_NAME}.zip" . -x "*.git*" -x "*.DS_Store"
cd ..

echo ""
echo "Build complete: ${MODULE_NAME}.zip"
echo "Size: $(ls -lh ${MODULE_NAME}.zip | awk '{print $5}')"
