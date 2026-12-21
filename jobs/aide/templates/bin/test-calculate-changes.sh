#!/bin/bash

# Source the function
source ./calculate-changes

# Create test directory structure
TEST_DIR="./test_scenarios"
mkdir -p "$TEST_DIR"

# Test counters
TOTAL_TESTS=0
FAILED_TESTS=0
PASSED_TESTS=0

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to create a test scenario
create_test_scenario() {
    local scenario_name=$1
    local scenario_dir="${TEST_DIR}/${scenario_name}"
    mkdir -p "$scenario_dir"
    
    # Create log file for this scenario
    local log_file="${scenario_dir}/test.log"
    > "$log_file"
    
    echo "=== Testing scenario: $scenario_name ===" | tee -a "$log_file"
}

# Function to check test result
check_test_result() {
    local test_name=$1
    local actual=$2
    local expected=$3
    local log_file=$4
    
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
    
    if [ "$actual" -eq "$expected" ]; then
        echo -e "${GREEN}✓ PASS${NC}: $test_name - Result: $actual (expected: $expected)" | tee -a "$log_file"
        PASSED_TESTS=$((PASSED_TESTS + 1))
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}: $test_name - Result: $actual (expected: $expected)" | tee -a "$log_file"
        FAILED_TESTS=$((FAILED_TESTS + 1))
        return 1
    fi
}

# ######################################################################################
# Scenario 1: Test with only bosh_ changes, changed files are in the allowed list only
# ######################################################################################

test_scenario_1() {
    local scenario="scenario1_bosh_changes_only"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"
    
    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     2

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: ./test_scenarios/scenario1_bosh_changes_only/passwd
f > .: ./test_scenarios/scenario1_bosh_changes_only/group

---------------------------------------------------
EOF
    
    # Create test files with bosh_ changes
    echo "root:x:0:0:root:/root:/bin/bash" > "${scenario_dir}/passwd-"
    echo "bosh_user1:x:1001:1001::/home/bosh_user1:/bin/bash" >> "${scenario_dir}/passwd-"
    
    echo "root:x:0:0:root:/root:/bin/bash" > "${scenario_dir}/passwd"
    echo "bosh_user1:x:1001:1001::/home/bosh_user1:/bin/bash" >> "${scenario_dir}/passwd"
    echo "bosh_user2:x:1002:1002::/home/bosh_user2:/bin/bash" >> "${scenario_dir}/passwd"
    
    echo "root:x:0:" > "${scenario_dir}/group-"
    echo "bosh_group1:x:1001:" >> "${scenario_dir}/group-"
    
    echo "root:x:0:" > "${scenario_dir}/group"
    echo "bosh_group1:x:1001:" >> "${scenario_dir}/group"
    echo "bosh_group2:x:1002:" >> "${scenario_dir}/group"
    
    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 1: bosh_ changes only" "$result" "0" "$log_file"
}


# ######################################################################################
# Scenario 2: Test with non-bosh changes, changed file is in allowed list
# ######################################################################################
test_scenario_2() {
    local scenario="scenario2_non_bosh_changes"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"
    
    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     1

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: ./test_scenarios/scenario2_non_bosh_changes/passwd

---------------------------------------------------
EOF
    
    # Create test files with non-bosh changes
    echo "root:x:0:0:root:/root:/bin/bash" > "${scenario_dir}/passwd-"
    echo "user1:x:1001:1001::/home/user1:/bin/bash" >> "${scenario_dir}/passwd-"
    
    echo "root:x:0:0:root:/root:/bin/bash" > "${scenario_dir}/passwd"
    echo "user1:x:1001:1001::/home/user1:/bin/bash" >> "${scenario_dir}/passwd"
    echo "user2:x:1002:1002::/home/user2:/bin/bash" >> "${scenario_dir}/passwd"
    
    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 2: non-bosh changes" "$result" "1" "$log_file"
}

# ######################################################################################
# Scenario 3: Test with mixed files inside and outside allowed list
# ######################################################################################
test_scenario_3() {
    local scenario="scenario3_outside_allowed_list"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"
    
    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     3

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: /etc/hosts
f > .: ./test_scenarios/scenario3_outside_allowed_list/passwd
f > .: /var/log/syslog

---------------------------------------------------
EOF
    
    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 3: files outside allowed list" "$result" "3" "$log_file"
}

# ######################################################################################
# Scenario 4: Test with zero changes
# ######################################################################################
test_scenario_4() {
    local scenario="scenario4_zero_changes"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"
    
    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     0

---------------------------------------------------
EOF
    
    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 4: zero changes" "$result" "0" "$log_file"
}

# ######################################################################################
# Scenario 5: Test with invalid report format
# ######################################################################################
test_scenario_5() {
    local scenario="scenario5_invalid_report"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"
    
    # Create test report.txt with invalid format
    cat > "${scenario_dir}/report.txt" << 'EOF'
This is not a valid AIDE report
EOF
    
    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 5: invalid report format" "$result" "0" "$log_file"
}

# ######################################################################################
# Scenario 6: Test with mixed bosh_ and non-bosh_ changes, files are all in allowed list
# ######################################################################################
test_scenario_6() {
    local scenario="scenario6_mixed_changes"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"
    
    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     2

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: ./test_scenarios/scenario6_mixed_changes/passwd
f > .: ./test_scenarios/scenario6_mixed_changes/group

---------------------------------------------------
EOF
    
    # Create passwd files with non-bosh changes
    echo "root:x:0:0:root:/root:/bin/bash" > "${scenario_dir}/passwd-"
    echo "user1:x:1001:1001::/home/user1:/bin/bash" >> "${scenario_dir}/passwd-"
    
    echo "root:x:0:0:root:/root:/bin/bash" > "${scenario_dir}/passwd"
    echo "user1:x:1001:1001::/home/user1:/bin/bash" >> "${scenario_dir}/passwd"
    echo "user2:x:1002:1002::/home/user2:/bin/bash" >> "${scenario_dir}/passwd"
    
    # Create group files with bosh_ changes only
    echo "root:x:0:" > "${scenario_dir}/group-"
    echo "bosh_group1:x:1001:" >> "${scenario_dir}/group-"
    
    echo "root:x:0:" > "${scenario_dir}/group"
    echo "bosh_group1:x:1001:" >> "${scenario_dir}/group"
    echo "bosh_group2:x:1002:" >> "${scenario_dir}/group"
    
    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 6: mixed bosh_ and non-bosh_ changes" "$result" "1" "$log_file"
}


# ######################################################################################
# Scenario 7: Test /etc/shadow file with changes that should be ignored (password date changes only)
# ######################################################################################

test_scenario_7() {
    local scenario="scenario7_shadow_changes"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"
    
    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     0

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: ./test_scenarios/scenario7_shadow_changes/shadow

---------------------------------------------------
EOF
    
    # Create test files with vcap date changes
    echo 'vcap:$6$blorp$EK9JEgz2NAblrop:20000:1:90:7:30::' > "${scenario_dir}/shadow-"
    echo 'vcap:$6$blorp$EK9JEgz2NAblrop:21234:1:90:7:30::' > "${scenario_dir}/shadow"
   
    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 7: shadow changes" "$result" "0" "$log_file"
}

# ######################################################################################
# Scenario 8: Test /etc/shadow file with changes that should be not be ignored (something other than password date changes)
# ######################################################################################

test_scenario_8() {
    local scenario="scenario8_shadow_changes"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"
    
    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     1

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: ./test_scenarios/scenario8_shadow_changes/shadow

---------------------------------------------------
EOF
    
    # Create test files with vcap date changes
    echo 'not-vcap:$6$blorp$EK9JEgz2NAblrop:20000:1:90:7:30::' > "${scenario_dir}/shadow-"
    echo 'vcap:$6$blorp$EK9JEgz2NAblrop:21234:1:90:7:30::' > "${scenario_dir}/shadow"
   
    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 8: shadow changes" "$result" "1" "$log_file"
}


# ######################################################################################
# Scenario 9: /etc/sysctl.conf change where last non-empty line is the expected marker
#             -> should be ignored (0)
# ######################################################################################

test_scenario_9() {
    local scenario="scenario9_sysctl_marker_present"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"

    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     1

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: ./test_scenarios/scenario9_sysctl_marker_present/sysctl.conf

---------------------------------------------------
EOF

    # sysctl.conf ending with the expected marker (plus trailing blank lines
    # to prove the "last non-empty line" logic tolerates trailing whitespace)
    cat > "${scenario_dir}/sysctl.conf" << 'EOF'
kernel.randomize_va_space = 2
net.ipv4.conf.all.rp_filter=1
net.ipv4.tcp_syncookies=1
net.ipv4.route.flush=1

EOF

    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 9: sysctl.conf with expected marker" "$result" "0" "$log_file"
}

# ######################################################################################
# Scenario 10: /etc/sysctl.conf change where last non-empty line is NOT the marker
#              -> should be counted (1)
# ######################################################################################

test_scenario_10() {
    local scenario="scenario10_sysctl_marker_absent"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"

    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     1

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: ./test_scenarios/scenario10_sysctl_marker_absent/sysctl.conf

---------------------------------------------------
EOF

    # sysctl.conf NOT ending with the expected marker
    cat > "${scenario_dir}/sysctl.conf" << 'EOF'
kernel.randomize_va_space = 2
net.ipv4.route.flush=1
net.ipv4.ip_forward=1
EOF

    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 10: sysctl.conf without expected marker as last line" "$result" "1" "$log_file"
}

# ######################################################################################
# Scenario 11: sysctl.conf (marker present, ignored) combined with a non-bosh passwd
#              change (counted) -> only the passwd change counts (1)
# ######################################################################################

test_scenario_11() {
    local scenario="scenario11_sysctl_marker_plus_passwd"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"

    # Create test report.txt
    cat > "${scenario_dir}/report.txt" << 'EOF'
Changed entries:     2

---------------------------------------------------
Changed entries:
---------------------------------------------------

f > .: ./test_scenarios/scenario11_sysctl_marker_plus_passwd/sysctl.conf
f > .: ./test_scenarios/scenario11_sysctl_marker_plus_passwd/passwd

---------------------------------------------------
EOF

    # sysctl.conf ending with the expected marker -> ignored
    cat > "${scenario_dir}/sysctl.conf" << 'EOF'
kernel.randomize_va_space = 2
net.ipv4.route.flush=1
EOF

    # passwd with a non-bosh change -> counted
    echo "root:x:0:0:root:/root:/bin/bash" > "${scenario_dir}/passwd-"
    echo "user1:x:1001:1001::/home/user1:/bin/bash" >> "${scenario_dir}/passwd-"

    echo "root:x:0:0:root:/root:/bin/bash" > "${scenario_dir}/passwd"
    echo "user1:x:1001:1001::/home/user1:/bin/bash" >> "${scenario_dir}/passwd"
    echo "user2:x:1002:1002::/home/user2:/bin/bash" >> "${scenario_dir}/passwd"

    # Run the test
    local result=$(calculate_changes "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 11: sysctl.conf marker ignored + passwd counted" "$result" "1" "$log_file"
}


# ######################################################################################
# Helpers for calculate_added scenarios (Nessus CPUQuota systemd drop-in)
# ######################################################################################

write_added_report() {
    local scenario_dir=$1
    local count=$2
    shift 2
    {
        echo "Summary:"
        echo "  Total number of entries:      77468"
        echo "  Added entries:                ${count}"
        echo "  Removed entries:              0"
        echo "  Changed entries:              1"
        echo ""
        echo "---------------------------------------------------"
        echo "Added entries:"
        echo "---------------------------------------------------"
        echo ""
        for line in "$@"; do
            echo "$line"
        done
        echo ""
        echo "---------------------------------------------------"
        echo "Changed entries:"
        echo "---------------------------------------------------"
        echo ""
        echo "d = ...    n : ${scenario_dir}"
        echo ""
        echo "---------------------------------------------------"
    } > "${scenario_dir}/report.txt"
}

write_nessus_dropin() {
    local scenario_dir=$1
    local content=$2
    mkdir -p "${scenario_dir}/system.control/nessusagent.service.d"
    printf '%s\n' "$content" > "${scenario_dir}/system.control/nessusagent.service.d/50-CPUQuota.conf"
}

NESSUS_DROPIN='# This is a drop-in unit file extension, created via "systemctl set-property"
# or an equivalent operation. Do not edit.
[Service]
CPUQuota=60%'

# ######################################################################################
# Scenario 12: only the Nessus CPUQuota drop-in entries were added -> 0
# ######################################################################################
test_scenario_12() {
    local scenario="scenario12_nessus_dropin_only"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"

    write_nessus_dropin "$scenario_dir" "$NESSUS_DROPIN"
    write_added_report "$scenario_dir" 3 \
        "d++++++++++++: ${scenario_dir}/system.control" \
        "d++++++++++++: ${scenario_dir}/system.control/nessusagent.service.d" \
        "f++++++++++++: ${scenario_dir}/system.control/nessusagent.service.d/50-CPUQuota.conf"

    local result=$(calculate_added "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 12: nessus CPUQuota drop-in only" "$result" "0" "$log_file"
}

# ######################################################################################
# Scenario 13: Nessus drop-in plus an unrelated added file -> 1
# ######################################################################################
test_scenario_13() {
    local scenario="scenario13_nessus_dropin_plus_other"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"

    write_nessus_dropin "$scenario_dir" "$NESSUS_DROPIN"
    write_added_report "$scenario_dir" 4 \
        "d++++++++++++: ${scenario_dir}/system.control" \
        "d++++++++++++: ${scenario_dir}/system.control/nessusagent.service.d" \
        "f++++++++++++: ${scenario_dir}/system.control/nessusagent.service.d/50-CPUQuota.conf" \
        "f++++++++++++: ${scenario_dir}/evil.sh"

    local result=$(calculate_added "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 13: nessus drop-in plus unrelated added file" "$result" "1" "$log_file"
}

# ######################################################################################
# Scenario 14: drop-in has unexpected content -> the file is counted (1)
# ######################################################################################
test_scenario_14() {
    local scenario="scenario14_nessus_dropin_bad_content"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"

    write_nessus_dropin "$scenario_dir" '[Service]
CPUQuota=60%
ExecStartPre=/tmp/evil.sh'
    write_added_report "$scenario_dir" 3 \
        "d++++++++++++: ${scenario_dir}/system.control" \
        "d++++++++++++: ${scenario_dir}/system.control/nessusagent.service.d" \
        "f++++++++++++: ${scenario_dir}/system.control/nessusagent.service.d/50-CPUQuota.conf"

    local result=$(calculate_added "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 14: nessus drop-in with unexpected content" "$result" "1" "$log_file"
}

# ######################################################################################
# Scenario 15: drop-in reported but missing on disk -> the file is counted (1)
# ######################################################################################
test_scenario_15() {
    local scenario="scenario15_nessus_dropin_missing"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"

    write_added_report "$scenario_dir" 3 \
        "d++++++++++++: ${scenario_dir}/system.control" \
        "d++++++++++++: ${scenario_dir}/system.control/nessusagent.service.d" \
        "f++++++++++++: ${scenario_dir}/system.control/nessusagent.service.d/50-CPUQuota.conf"

    local result=$(calculate_added "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 15: nessus drop-in missing on disk" "$result" "1" "$log_file"
}

# ######################################################################################
# Scenario 16: a different unit's drop-in under system.control -> counted
# ######################################################################################
test_scenario_16() {
    local scenario="scenario16_other_unit_dropin"
    create_test_scenario "$scenario"
    local scenario_dir="${TEST_DIR}/${scenario}"
    local log_file="${scenario_dir}/test.log"

    mkdir -p "${scenario_dir}/system.control/sshd.service.d"
    printf '[Service]\nCPUQuota=60%%\n' > "${scenario_dir}/system.control/sshd.service.d/50-CPUQuota.conf"
    write_added_report "$scenario_dir" 3 \
        "d++++++++++++: ${scenario_dir}/system.control" \
        "d++++++++++++: ${scenario_dir}/system.control/sshd.service.d" \
        "f++++++++++++: ${scenario_dir}/system.control/sshd.service.d/50-CPUQuota.conf"

    local result=$(calculate_added "$log_file" "${scenario_dir}/report.txt" "true" "$scenario_dir")
    check_test_result "Scenario 16: other unit drop-in still counted" "$result" "2" "$log_file"
}


# Function to print test summary
print_test_summary() {
    echo ""
    echo "======================================"
    echo "         TEST SUMMARY"
    echo "======================================"
    echo -e "Total tests:  ${YELLOW}$TOTAL_TESTS${NC}"
    echo -e "Passed:       ${GREEN}$PASSED_TESTS${NC}"
    echo -e "Failed:       ${RED}$FAILED_TESTS${NC}"
    echo ""
    
    if [ $FAILED_TESTS -eq 0 ]; then
        echo -e "${GREEN}All tests passed!${NC}"
        return 0
    else
        echo -e "${RED}$FAILED_TESTS test(s) failed!${NC}"
        echo ""
        echo "Check individual test logs in ${TEST_DIR} for details."
        return 1
    fi
}

# Main test runner
main() {
    echo "Running calculate_changes tests..."
    echo "======================================"
    
    # Run all test scenarios
    test_scenario_1
    echo ""
    test_scenario_2
    echo ""
    test_scenario_3
    echo ""
    test_scenario_4
    echo ""
    test_scenario_5
    echo ""
    test_scenario_6
    echo ""
    test_scenario_7
    echo ""
    test_scenario_8
    echo ""
    test_scenario_9
    echo ""
    test_scenario_10
    echo ""
    test_scenario_11
    echo ""
    test_scenario_12
    echo ""
    test_scenario_13
    echo ""
    test_scenario_14
    echo ""
    test_scenario_15
    echo ""
    test_scenario_16
    
    # Print summary
    print_test_summary
    
    # Exit with appropriate code
    if [ $FAILED_TESTS -gt 0 ]; then
        exit 1
    else
        exit 0
    fi
}

# Run the tests
main