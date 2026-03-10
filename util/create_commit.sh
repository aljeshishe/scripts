#!/bin/bash
set -ex

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

REPO=git@gitlab.alberblanc.com:trading/botik/changedetection.io.git 		# change

COMMITS_COUNT=10							   			# change
COMMITS_COUNT=$((COMMITS_COUNT + $RANDOM % 10 - 5))	    # COMMITS_COUNT +-5
echo "COMMIT_COUNT=$COMMITS_COUNT"

SLEEP_SECS=1700
SLEEP_SECS=$((SLEEP_SECS + $RANDOM % 100))			# SLEEP_SECS + 100secs
echo "SLEEP_SECS=$SLEEP_SECS"

DEV_BRANCH=_dev								   	 
WORK_PATH=/tmp/repo_$(uuidgen)
GREEN="\033[32m"
RESET="\033[0m"
TMP_KEY_FILE="$SCRIPT_DIR/tmp"
SSH_KEY_PATH="$SCRIPT_DIR/tmp1"

trap 'echo "Last command exit code: $?"' EXIT

# Check if tmp key file exists, if not ask user to provide SSH key content
if [ ! -f "$TMP_KEY_FILE" ]; then
    echo -e "$GREEN No SSH key found. Please enter the SSH private key content: $RESET"
    echo "Press Ctrl+D when done entering the key."
    SSH_KEY_CONTENT=$(cat)
    echo "$SSH_KEY_CONTENT" | base64 > "$TMP_KEY_FILE"
    echo -e "$GREEN SSH key saved to $TMP_KEY_FILE (base64 encoded) $RESET"
fi

setup_ssh_key() {
	base64 -d "$TMP_KEY_FILE" > "$SSH_KEY_PATH"
	chmod 600 "$SSH_KEY_PATH"
	export GIT_SSH_COMMAND="ssh -i $SSH_KEY_PATH -o StrictHostKeyChecking=no"
}

get_message() {
	ALL_MESSAGES=("quickfix" "bugix" "upd" "up" "removed commented code" "added verbose" "update version" "renamed methods" "refactoring" "using other data" \
	"fixed style" "format" "fixed lines" "updated style" "fix" "minor improvements" "wip")
	MESSAGES_COUNT=${#ALL_MESSAGES[@]}
	MESSAGE=${ALL_MESSAGES[ $RANDOM % ${MESSAGES_COUNT}  ]}
	echo ${MESSAGE}
}

get_branch_name() {
	ALL_NAMES=("_cleanup" "_verbose" "_fix" "_fast_reader" "_update" "_reconnect_error" "_exp" "_experiment" "wip" "test" \
	"_bugfix" "_top" "_atts" "_fix_style" "_attributes" "_fix" "_format" "_versions" "_experiment" "_utils")
	NAMES_COUNT=${#ALL_NAMES[@]}
	NAME=${ALL_NAMES[ $RANDOM % ${NAMES_COUNT}  ]}
	echo ${NAME}
}

setup_ssh_key

echo -e "$GREEN cloning repo ${REPO} to ${WORK_PATH} $RESET"
git clone ${REPO} ${WORK_PATH} > /dev/null
cd ${WORK_PATH}

echo -e "$GREEN Ensure dev branch ${DEV_BRANCH} exists $RESET"
git switch --quiet $DEV_BRANCH || echo "🌱 Branch '$DEV_BRANCH' does not exist. Creating new branch..." && \
							git checkout -b "$DEV_BRANCH" && \
							git push -u origin "$DEV_BRANCH"


echo -e "$GREEN Adding modifications to ${COMMITS_COUNT} files $RESET"
copilot --model claude-sonnet-4 -p "do any modification to code. Modify ${COMMITS_COUNT} files. It should be simple modifications 1-10 lines. It could be refactoring, new feature, code style, etc. It's ok if code breaks" --add-dir ${WORK_PATH} --allow-all-tools

sleep $SLEEP_SECS

echo -e "$GREEN Creating feature branch $RESET"
FEAT_BRANCH=$(get_branch_name)
git checkout -b "$FEAT_BRANCH"
git push -u origin "$FEAT_BRANCH"

echo -e "$GREEN Pushing files $RESET"
for file in $(git diff --name-only); do
  sleep $SLEEP_SECS
  git add "$file"
  git commit -m "$(get_message)" || continue
  git push  > /dev/null
done

echo -e "$GREEN Merging $RESET"
git switch ${DEV_BRANCH}
git pull origin ${DEV_BRANCH}
git merge --no-ff ${FEAT_BRANCH} -m "Merging branch ${FEAT_BRANCH} into ${DEV_BRANCH}" || exit 1
git push origin ${DEV_BRANCH}
# exit 0

echo -e "$GREEN deleting branch ${FEAT_BRANCH} $RESET"
git branch -d ${FEAT_BRANCH} > /dev/null
git push origin --delete ${FEAT_BRANCH} > /dev/null

rm -f "$SSH_KEY_PATH"
rm -rf $WORK_PATH


