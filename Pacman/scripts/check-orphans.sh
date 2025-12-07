#!/bin/bash

# Colors for better readability
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${CYAN}Starting manual orphan check...${NC}"
echo -e "${YELLOW}Note: This loops through every dependency manually. It might take a moment.${NC}"
echo "---------------------------------------------------"

# Array to hold identified orphans
orphans=()

# 1. List all packages installed as dependencies (-Qd)
# We use -q (quiet) to get just the package names for the loop
dependencies=$(pacman -Qdq)

# Initialize counter for visual feedback
total_deps=$(echo "$dependencies" | wc -l)
current=0

# 2. Loop through each dependency
for pkg in $dependencies; do
  ((current++))

  # specific logic requested: Run -Qi and grep for Required By
  # We use awk to trim whitespace and get the value after the colon
  req_status=$(pacman -Qi "$pkg" | grep "^Required By" | awk -F: '{print $2}' | xargs)

  # Print progress (optional, but helpful for manual loops)
  echo -ne "\rChecking $current/$total_deps: $pkg... "

  # 3. Check if Required By is "None"
  if [[ "$req_status" == "None" ]]; then
    orphans+=("$pkg")
  fi
done

echo -e "\n---------------------------------------------------"

# 4. Check if we found any orphans
if [ ${#orphans[@]} -eq 0 ]; then
  echo -e "${GREEN}No orphan packages found! Your system is clean.${NC}"
  exit 0
fi

# 5. Print the list to the user
echo -e "${RED}Found ${#orphans[@]} orphan package(s):${NC}"
for orphan in "${orphans[@]}"; do
  echo -e "  - $orphan"
done

echo "---------------------------------------------------"

# 6. Prompt to uninstall
read -p "Do you want to uninstall these packages? (y/N): " response

if [[ "$response" =~ ^[Yy]$ ]]; then
  echo -e "${CYAN}Removing packages...${NC}"
  # Using -Rns to remove the package, its configuration, and unneeded dependencies created by it
  sudo pacman -Rns "${orphans[@]}"
else
  echo -e "${YELLOW}Operation cancelled.${NC}"
fi
