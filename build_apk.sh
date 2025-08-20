#!/bin/bash

echo "🚀 Flutter Tour Booking App - Build Script"
echo "==========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    print_error "Flutter is not installed or not in PATH"
    exit 1
fi

print_status "Flutter version:"
flutter --version

# Clean previous builds
print_status "Cleaning previous builds..."
flutter clean

# Get dependencies
print_status "Getting dependencies..."
flutter pub get

# Check Flutter doctor
print_status "Checking Flutter environment..."
flutter doctor

# Ask user for build type
echo ""
echo "Choose build type:"
echo "1) Debug APK (Fast, larger size)"
echo "2) Release APK (Optimized)"
echo "3) Release APK with ABI split (Recommended)"
echo "4) App Bundle for Play Store"
read -p "Enter your choice (1-4): " choice

case $choice in
    1)
        print_status "Building Debug APK..."
        flutter build apk --debug
        APK_PATH="build/app/outputs/flutter-apk/app-debug.apk"
        ;;
    2)
        print_status "Building Release APK..."
        flutter build apk --release
        APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
        ;;
    3)
        print_status "Building Release APK with ABI split..."
        flutter build apk --release --split-per-abi
        APK_PATH="build/app/outputs/flutter-apk/"
        ;;
    4)
        print_status "Building App Bundle..."
        flutter build appbundle --release
        APK_PATH="build/app/outputs/bundle/release/app-release.aab"
        ;;
    *)
        print_error "Invalid choice. Building Release APK as default..."
        flutter build apk --release
        APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
        ;;
esac

# Check if build was successful
if [ $? -eq 0 ]; then
    print_success "Build completed successfully!"
    echo ""
    print_status "Output files location:"
    echo "📁 $APK_PATH"
    
    # Show file size if it's a single file
    if [ -f "$APK_PATH" ]; then
        FILE_SIZE=$(du -h "$APK_PATH" | cut -f1)
        print_status "File size: $FILE_SIZE"
    else
        print_status "Multiple files created in: $APK_PATH"
        ls -lh "$APK_PATH"*.apk 2>/dev/null || ls -lh "$APK_PATH"*.aab 2>/dev/null
    fi
    
    echo ""
    print_success "🎉 Build process completed!"
    print_status "You can now install the APK on your Android device."
else
    print_error "Build failed! Please check the error messages above."
    exit 1
fi

echo ""
echo "==========================================="
echo "Build script finished"