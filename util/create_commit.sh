#!/bin/bash
set -ex

REPO=git@gitlab.alberblanc.com:aleksei.grachev/clearml.git # change
COMMITS_COUNT=10										   # change
COMMITS_COUNT=$((COMMITS_COUNT + RANDOM % 10 - 5))		   # if not commented will be COMMITS_COUNT +-5
echo "COMMIT_COUNT=$COMMITS_COUNT"
SLEEP_SECS=1843
WORK_PATH=/tmp/repo_$(uuidgen)

trap 'echo "Last command exit code: $?"' EXIT
get_message() {
	ALL_MESSAGES=("removed commented code" "added verbose" "update version" "renamed methods" "refactoring" "using other data" "fixed style" "format" "fixed lines" "updated style", "fix", "minor improvements")
	MESSAGES_COUNT=${#ALL_MESSAGES[@]}
	MESSAGE=${ALL_MESSAGES[ $RANDOM % ${MESSAGES_COUNT}  ]}
	echo ${MESSAGE}
}

get_branch_name() {
	ALL_NAMES=("32_cleanup" "44_fast_reader" "32_update" "54_new_cluster" "30_fix_cluster" "34_reconnect_error" "54_fix_style" "43_attributes" "56_fix" "34_storage" "90_format" "43_versions")
	NAMES_COUNT=${#ALL_NAMES[@]}
	NAME=${ALL_NAMES[ $RANDOM % ${NAMES_COUNT}  ]}
	echo ${NAME}
}

echo installing autopep8
python3 -m pip install autopep8

echo cloning repo ${REPO} to ${WORK_PATH}
git clone ${REPO} ${WORK_PATH} > /dev/null
cd ${WORK_PATH}


BRANCH_NAME=$(get_branch_name)
echo creating branch: ${BRANCH_NAME}
git branch ${BRANCH_NAME} > /dev/null
git checkout ${BRANCH_NAME} > /dev/null
git push --set-upstream origin ${BRANCH_NAME} > /dev/null


for i in $( seq 0 ${COMMITS_COUNT} )
do
	FILE_TO_CHANGE=$(find . -type f -name "*.py" -size +1k -print0 | shuf -n 1 -z | xargs -0 echo)
	echo fixing file ${FILE_TO_CHANGE}
	python3 -m autopep8 -i --max-line-length 50 -a ${FILE_TO_CHANGE}
	git add ${FILE_TO_CHANGE}
	git commit -m "$(get_message)" || continue
	git push  > /dev/null
	sleep $SLEEP_SECS
done

# exit 0

echo deleting branch ${BRANCH_NAME}
git checkout master > /dev/null
git branch -d ${BRANCH_NAME} > /dev/null
git push origin --delete ${BRANCH_NAME} > /dev/null

rm -rf $WORK_PATH


