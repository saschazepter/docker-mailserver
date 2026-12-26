load "${REPOSITORY_ROOT}/test/helper/common"

BATS_TEST_NAME_PREFIX='[Security] (TLS) (DMS_SSL_TYPE) '

# Only runs `_setup_ssl` (and then `${2}`), without starting DMS
function _run_setup_ssl() {
  run docker run --rm --env DMS_SSL_TYPE="${1}" --entrypoint /bin/bash "${IMAGE_NAME:?}" \
    -c "source /usr/local/lib/dms/helpers/index.sh; _shutdown() { echo \"\${1}\"; exit 1; }; _setup_ssl; ${2:-}"
}

@test "startup should fail without a value" {
  _run_setup_ssl ''
  assert_failure
  assert_output --partial "'DMS_SSL_TYPE' is required"
}

@test "'none' should disable TLS for inbound connections only" {
  _run_setup_ssl 'none' 'postconf smtpd_tls_security_level smtp_tls_security_level; postconf -P submission/inet/smtpd_tls_security_level submissions/inet/smtpd_tls_wrappermode; grep -E "^(ssl|auth_allow_cleartext) =" /etc/dovecot/dovecot.conf'
  assert_success
  assert_line 'smtpd_tls_security_level = none'
  assert_line 'smtp_tls_security_level = may'
  assert_line 'submission/inet/smtpd_tls_security_level = none'
  assert_line 'submissions/inet/smtpd_tls_wrappermode = no'
  assert_line 'ssl = no'
  assert_line 'auth_allow_cleartext = yes'
}
