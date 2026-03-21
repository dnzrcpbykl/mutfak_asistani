#!/bin/bash
OUTPUT="project_export.txt"
> "$OUTPUT"

echo "Directory structure:" >> "$OUTPUT"
find lib -type f -name "*.dart" | sort >> "$OUTPUT"
echo "" >> "$OUTPUT"

find lib -type f -name "*.dart" | sort | while read file; do
  echo "" >> "$OUTPUT"
  echo "================================================" >> "$OUTPUT"
  echo "FILE: $file" >> "$OUTPUT"
  echo "================================================" >> "$OUTPUT"
  cat "$file" >> "$OUTPUT"
  echo "" >> "$OUTPUT"
done

echo "pubspec.yaml:" >> "$OUTPUT"
cat pubspec.yaml >> "$OUTPUT"

echo "Export tamamlandı: $OUTPUT"
