load("//lib/units.star", "oneshot")

QUEUE = "HP_OfficeJet_Pro_8020"

# lpadmin asks the printer for its capabilities, so the queue is made on the first boot or apply
# that can reach it, and once its PPD is there the unit is skipped.
PRINTER = [
    service("cups.socket"),
    oneshot(
        "office-printer",
        "/usr/bin/lpadmin -p %s -E -v ipp://HPB0227A95C2E3.local:631/ipp/print -m everywhere -D 'HP OfficeJet Pro 8020' -o PageSize=A4" % QUEUE,
        "Add the HP OfficeJet Pro 8020 print queue",
        ExecStartPost = "/usr/bin/lpadmin -d " + QUEUE,
        remain = False,
        unit = {
            "Wants": "network-online.target",
            "After": "network-online.target cups.socket",
            "Requires": "cups.socket",
            "ConditionPathExists": "!/etc/cups/ppd/%s.ppd" % QUEUE,
        },
    ),
]
