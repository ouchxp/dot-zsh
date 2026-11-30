# Generic Pritunl connect/disconnect. Reads the PIN and OTP from 1Password.
#
# Usage: pritunl-vpn {connect|disconnect} [profile]
#
# Settings come from environment variables or from a config file.
# Environment variables win over the file. The file holds references only,
# never secrets.
#
# Config file (zsh syntax, sourced):
#   $PRITUNL_VPN_CONFIG, else
#   ${XDG_CONFIG_HOME:-$HOME/.config}/pritunl-vpn/<profile>.conf
# <profile> is the second argument, else $PRITUNL_VPN_PROFILE, else "default".
#
# Settings:
#   PRITUNL_VPN_ID         Required. Pritunl profile ID (see `pritunl-client list`).
#   PRITUNL_VPN_PIN_REF    1Password reference of the PIN, e.g. op://<vault>/<item>/<field>.
#   PRITUNL_VPN_OTP_ITEM   1Password item that has the one-time password field.
#   PRITUNL_VPN_OTP_VAULT  Vault of that item. Optional.
#   PRITUNL_VPN_CLI        Path of pritunl-client. Default: the macOS app path.
#
# Example ~/.config/pritunl-vpn/work.conf:
#   PRITUNL_VPN_ID=abcdef123456
#   PRITUNL_VPN_PIN_REF='op://Private/My VPN/username'
#   PRITUNL_VPN_OTP_ITEM='My VPN'
#   PRITUNL_VPN_OTP_VAULT=Private
pritunl-vpn() {
  emulate -L zsh
  unsetopt xtrace verbose

  local action="${1:-}" profile="${2:-${PRITUNL_VPN_PROFILE:-default}}"
  case "$action" in
    connect|disconnect) ;;
    *)
      print -u2 -- 'Usage: pritunl-vpn {connect|disconnect} [profile]'
      return 2
      ;;
  esac

  # Save environment values first: the config file may set the same names.
  local -A from_env
  local key name
  for key in ID PIN_REF OTP_ITEM OTP_VAULT CLI; do
    name="PRITUNL_VPN_$key"
    [[ -n "${(P)name}" ]] && from_env[$key]="${(P)name}"
  done

  # Local copies keep one profile's values from leaking into the next call.
  local PRITUNL_VPN_ID PRITUNL_VPN_PIN_REF PRITUNL_VPN_OTP_ITEM PRITUNL_VPN_OTP_VAULT PRITUNL_VPN_CLI

  local conf="${PRITUNL_VPN_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/pritunl-vpn/$profile.conf}"
  if [[ -r "$conf" ]]; then
    source "$conf"
  elif [[ -n "${PRITUNL_VPN_CONFIG:-}" ]]; then
    print -u2 -- "pritunl-vpn: Cannot read config file: $conf"
    return 1
  fi

  for key in ${(k)from_env}; do
    typeset "PRITUNL_VPN_$key=${from_env[$key]}"
  done

  if [[ -z "$PRITUNL_VPN_ID" ]]; then
    print -u2 -- "pritunl-vpn: PRITUNL_VPN_ID not set. Set it in the environment or in $conf"
    return 1
  fi

  local cli="${PRITUNL_VPN_CLI:-/Applications/Pritunl.app/Contents/Resources/pritunl-client}"
  if [[ "$action" == disconnect ]]; then
    "$cli" stop "$PRITUNL_VPN_ID"
    return $?
  fi

  local op_cli=''
  if [[ -n "$PRITUNL_VPN_PIN_REF$PRITUNL_VPN_OTP_ITEM" ]]; then
    op_cli=$(command -v op) || {
      print -u2 -- 'pritunl-vpn: Install 1Password CLI before connecting.'
      return 1
    }
  fi

  # A pseudo-terminal keeps credentials out of arguments and exported variables.
  /usr/bin/expect -N -n -f - "$cli" "$PRITUNL_VPN_ID" "$op_cli" "$PRITUNL_VPN_PIN_REF" "$PRITUNL_VPN_OTP_VAULT" "$PRITUNL_VPN_OTP_ITEM" <<'EXPECT'
log_user 0
log_file
exp_internal 0
set timeout 30
set stty_init -echo
lassign $argv cli profile_id op_cli pin_reference vault item

spawn -noecho $cli start $profile_id --password-read
expect {
    -exact "Pin: " {
        if {$pin_reference eq ""} {
            puts stderr "pritunl-vpn: Pritunl asked for a PIN but PRITUNL_VPN_PIN_REF is not set."
            exit 1
        }
        if {[catch {exec $op_cli read $pin_reference} pin] || $pin eq "" || [regexp {[\r\n]} $pin]} {
            puts stderr "pritunl-vpn: Could not read the PIN. Check 1Password CLI integration and the PIN reference."
            exit 1
        }
        send -- "$pin\r"
        unset pin
        exp_continue
    }
    -exact "Authenticator Passcode: " {
        if {$item eq ""} {
            puts stderr "pritunl-vpn: Pritunl asked for an OTP but PRITUNL_VPN_OTP_ITEM is not set."
            exit 1
        }
        set op_cmd [list $op_cli item get $item --otp]
        if {$vault ne ""} {
            lappend op_cmd --vault $vault
        }
        if {[catch {exec {*}$op_cmd} otp] || ![regexp {^[0-9]+$} $otp]} {
            puts stderr "pritunl-vpn: Could not read the OTP. Check the item's one-time password field in 1Password."
            exit 1
        }
        send -- "$otp\r"
        unset otp
        exp_continue
    }
    timeout {
        puts stderr "pritunl-vpn: Timed out waiting for Pritunl's PIN or OTP prompt."
        exit 1
    }
    eof {}
}

set result [wait]
if {[lindex $result 2] != 0 || [llength $result] != 4} {
    puts stderr "pritunl-vpn: Pritunl did not exit normally."
    exit 1
}
set code [lindex $result 3]
if {$code != 0} {
    puts stderr "pritunl-vpn: Pritunl start failed (exit $code). Check the Pritunl app for details."
    exit $code
}
puts "Connection requested. Check the Pritunl app for connection status."
EXPECT
}
