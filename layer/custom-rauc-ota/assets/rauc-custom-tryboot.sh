#!/bin/sh

# RAUC Custom Bootloader Backend for Native Tryboot
# Implements: get-primary, set-primary, get-state, set-state

get_active_partition() {
    # Reads the active hardware slot from the device tree
    cat /proc/device-tree/chosen/bootloader/partition 2>/dev/null | tr -d '\0'
}

case "$1" in
    get-primary)
        # Return the current persistent active slot based on autoboot.txt
        # boot_partition=2 is A, boot_partition=3 is B
        # NOTE: rpi-image-gen sets the global autoboot.txt in partition 1, which mounts to /boot in the ab_userdata layout.
        if grep -q "^boot_partition=2" /boot/autoboot.txt; then
            echo "A"
        elif grep -q "^boot_partition=3" /boot/autoboot.txt; then
            echo "B"
        else
            echo "A"
        fi
        ;;
    set-primary)
        # Triggered by RAUC after installation is complete to prepare for next boot.
        # Here we only trigger the ephemeral Tryboot flag.
        SLOT_NAME="$2"
        # We assume RAUC knows the correct slot to try. We just tell the Pi to tryboot.
        vcmailbox 0x00038064 4 0 1 >/dev/null 2>&1
        ;;
    get-state)
        SLOT_NAME="$2"
        # We return 'good' for the current active slot
        PART=$(get_active_partition)
        if [ "$PART" = "2" ] && [ "$SLOT_NAME" = "A" ]; then
            echo "good"
        elif [ "$PART" = "3" ] && [ "$SLOT_NAME" = "B" ]; then
            echo "good"
        else
            echo "bad"
        fi
        ;;
    set-state)
        # Triggered by `rauc status mark-good` to permanently commit.
        # We atomicaly update /boot/autoboot.txt.
        SLOT_NAME="$2"
        STATE="$3"
        if [ "$STATE" = "bad" ]; then
            :
        else
            TMP_AUTOBOOT=$(mktemp /boot/autoboot.tmp.XXXXXX)

            if [ "$SLOT_NAME" = "A" ]; then
                cat > "$TMP_AUTOBOOT" << 'AUTOBOOT'
[all]
tryboot_a_b=1
boot_partition=2

[tryboot]
boot_partition=3
AUTOBOOT
            elif [ "$SLOT_NAME" = "B" ]; then
                cat > "$TMP_AUTOBOOT" << 'AUTOBOOT'
[all]
tryboot_a_b=1
boot_partition=3

[tryboot]
boot_partition=2
AUTOBOOT
            else
                echo "Unknown slot: $SLOT_NAME" >&2
                rm -f "$TMP_AUTOBOOT"
                return 1
            fi

            mv "$TMP_AUTOBOOT" /boot/autoboot.txt
            sync
        fi
        ;;
    *)
        echo "Unknown command: $1" >&2
        return 1
        ;;
esac
