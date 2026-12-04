toplevel=$1
spec=$(readlink -f "$toplevel/specialisation/$SPECIALISATION")
dst="$ESP/EFI/cachyos-eac"
label="CachyOS EAC"

# O kernel do EAC precisa estar assinado SÓ pela CA do CachyOS. Este script nunca assina nada.
sbverify --cert "$CA" "$spec/kernel" >/dev/null || {
  echo "easy-anti-cheat: $spec/kernel is not signed by the CachyOS EAC CA" >&2
  exit 1
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

put() {
  cmp -s "$1" "$2" || install -m644 "$1" "$2"
}

mkdir -p "$dst" "$ESP/loader/entries"
put "$BOOT_EFI" "$dst/systemd-bootx64.efi"
put "$spec/kernel" "$dst/vmlinuz"
put "$spec/initrd" "$dst/initrd"
sbverify --cert "$CA" "$dst/vmlinuz" >/dev/null
sbverify --cert "$CA" "$dst/systemd-bootx64.efi" >/dev/null

printf 'title   %s\nsort-key zz-eac\nlinux   /EFI/cachyos-eac/vmlinuz\ninitrd  /EFI/cachyos-eac/initrd\noptions init=%s/init %s\n' \
  "$TITLE" "$spec" "$(cat "$spec/kernel-params")" >"$tmp/entry"
put "$tmp/entry" "$ESP/loader/entries/$ENTRY"

# Só o systemd-boot do CachyOS lê este arquivo (o Limine usa o limine.conf).
printf 'default %s\ntimeout 3\nconsole-mode keep\n' "$ENTRY" >"$tmp/loader.conf"
put "$tmp/loader.conf" "$ESP/loader/loader.conf"

# Cria a entrada de firmware se não existir. Não mexe no BootOrder (o firmware o reescreve):
# o acesso é por BootNext, via eac-boot-once.
list=$(efibootmgr)
if ! grep -F "$label" <<<"$list" >/dev/null; then
  dev=$(findmnt -no SOURCE "$ESP")
  efibootmgr --quiet --create-only \
    --disk "/dev/$(lsblk -no PKNAME "$dev")" \
    --part "$(cat "/sys/class/block/$(basename "$dev")/partition")" \
    --label "$label" \
    --loader '\EFI\cachyos-eac\systemd-bootx64.efi'
fi
