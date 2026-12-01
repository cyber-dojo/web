#!/bin/bash -Eeu
set -Eeu

readonly MY_DIR="$(cd "$( dirname "${0}" )" && pwd)"
export COVERAGE_ROOT="${1}" # /tmp/coverage
readonly TEST_LOG="${2}"    # test.log
export TEST_TYPE="${3}"     # server, coverage.rb covers test/${TEST_TYPE}/
shift; shift; shift

readonly TEST_FILES=(${MY_DIR}/${TEST_TYPE}/*_test.rb)
readonly TEST_ARGS=(${@})

readonly SCRIPT="
require '${MY_DIR}/coverage.rb'
%w(${TEST_FILES[*]}).shuffle.each{ |file|
  require file
}"

mkdir -p ${COVERAGE_ROOT}

set +e
export RUBYOPT='-W2 --enable-frozen-string-literal'
ruby -e "${SCRIPT}" -- ${TEST_ARGS[@]} 2>&1 | tee ${COVERAGE_ROOT}/${TEST_LOG}
STATUS=${PIPESTATUS[0]}
set -e

exit "${STATUS}"
