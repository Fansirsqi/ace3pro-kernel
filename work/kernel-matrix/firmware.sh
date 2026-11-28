ace3pro_supported_firmware() {
    awk -F= '
        {
            sub(/\r$/, "", $2)
            if ($1 ~ /^ro\.product(\.(vendor|odm|product|system|system_ext))?\.(device|model)$/ &&
                ($2 == "PJX110" || $2 == "OP5D06L1"))
                model = 1
            if ($1 ~ /^ro\.(system\.)?build\.version\.release$/ && $2 == "15")
                android = 1
            if ($1 ~ /^ro\.build\.(display\.id|version\.(ota|incremental|oplusrom))$/ &&
                $2 ~ /^PJX110_15\.0\.0\.860\(CN01\)$/)
                firmware = 1
            if ($1 ~ /^ro\.(system\.)?build\.fingerprint$/ &&
                $2 == "OnePlus/PJX110/OP5D06L1:15/UKQ1.231108.001/U.325ccad-12c7aa9-12c7aa8:user/release-keys")
                firmware = 1
            if ($1 ~ /^ro\.(system\.)?build\.version\.incremental$/ && $2 == "U.325ccad-12c7aa9-12c7aa8")
                firmware = 1
            if ($1 == "ro.build.version.ota" && $2 == "PJX110_11.C.37_1370_202509051526")
                firmware = 1
        }
        END { exit !(model && android && firmware) }
    ' "$@" 2>/dev/null
}
