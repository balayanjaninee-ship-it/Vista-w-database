import { useCallback, useEffect, useState } from "react";
import panelco3Logo from "./assets/panelco3-logo.png";

const PREFIX = "dvlic_";

const FIELD_IDS: string[] = [
  "plate_no", "date_time_dispatched", "driver_name", "cellphone_number",
  "kmage", "time_dispatched", "car_washed", "remarks",
  "checked_by", "approved_by",
];

export const CHECKLIST_ITEMS: { id: string; no: number | null; label: string }[] = [
  { id: "item_1", no: 1, label: "Hand and Foot Brake" },
  { id: "item_2", no: 2, label: "Headlights" },
  { id: "item_3", no: 3, label: "Tail Lights" },
  { id: "item_4", no: 4, label: "Signal Lights" },
  { id: "item_5", no: 5, label: "Engine oil" },
  { id: "item_6", no: 6, label: "Radiator Water" },
  { id: "item_7", no: 7, label: "Battery" },
  { id: "item_8", no: 8, label: "Air" },
  { id: "item_9", no: 9, label: "Gas" },
  { id: "item_10", no: 10, label: "Engine" },
  { id: "item_11", no: 11, label: "Tires" },
  { id: "item_12", no: 12, label: "Wiper Blade" },
  { id: "item_13", no: 13, label: "Windshield" },
  { id: "item_14", no: 14, label: "Bumper" },
  { id: "item_15", no: 15, label: "Horn" },
  { id: "item_16", no: 16, label: "Side Mirror" },
  { id: "item_17", no: 17, label: "Center Mirror" },
  { id: "item_18", no: 18, label: "Upholstery" },
  { id: "item_19", no: 19, label: "Seat Belt" },
  { id: "item_20", no: 20, label: "Doors" },
  { id: "item_21", no: 21, label: "Door Glass" },
  { id: "item_22", no: 22, label: "Body" },
  { id: "item_23", no: 23, label: "Early Warning Device" },
  { id: "item_24", no: 24, label: "Tools" },
  { id: "item_25", no: 25, label: "Photocopy of Vehicle Registration" },
  { id: "item_26", no: 26, label: "Others (Specify)" },
  { id: "item_27", no: null, label: "Cleanliness" },
];

function readField(id: string): string {
  try { return localStorage.getItem(PREFIX + id) ?? ""; } catch { return ""; }
}
function writeField(id: string, value: string): void {
  try {
    if (value) localStorage.setItem(PREFIX + id, value);
    else localStorage.removeItem(PREFIX + id);
  } catch { /* ignore */ }
}

export function readChecklistDocumentDraft(): Record<string, string> {
  const out: Record<string, string> = {};
  for (const id of FIELD_IDS) out[id] = readField(id);
  for (const item of CHECKLIST_ITEMS) {
    out[item.id + "_status"] = readField(item.id + "_status");
    out[item.id + "_remarks"] = readField(item.id + "_remarks");
  }
  return out;
}
export function clearChecklistDocumentDraft(): void {
  try {
    for (const id of FIELD_IDS) localStorage.removeItem(PREFIX + id);
    for (const item of CHECKLIST_ITEMS) {
      localStorage.removeItem(PREFIX + item.id + "_status");
      localStorage.removeItem(PREFIX + item.id + "_remarks");
    }
  } catch { /* ignore */ }
}

interface Props { defaults?: Record<string, string>; preview?: boolean; }

const inp: React.CSSProperties = {
  width: "100%", border: "none", borderBottom: "1px solid #000",
  background: "transparent", fontFamily: "Times New Roman, Times, serif",
  fontSize: 9, padding: "0 2px", outline: "none",
};

export default function VehicleChecklistDocument({ defaults, preview }: Props) {
  const [values, setValues] = useState<Record<string, string>>(() => {
    if (preview && defaults) return { ...defaults };
    const draft = readChecklistDocumentDraft();
    const merged = { ...draft };
    if (defaults) for (const [k, v] of Object.entries(defaults)) if (!merged[k]) merged[k] = v;
    return merged;
  });
  useEffect(() => {
    if (!defaults || preview) return;
    setValues((prev) => {
      const next = { ...prev }; let changed = false;
      for (const [k, v] of Object.entries(defaults)) if (!next[k]) { next[k] = v; changed = true; }
      return changed ? next : prev;
    });
  }, [defaults, preview]);

  const handle = useCallback((id: string, value: string) => {
    setValues((prev) => ({ ...prev, [id]: value }));
    writeField(id, value);
  }, []);

  const fieldValue = (id: string) => values[id] ?? "";
  const itemStatus = (id: string) => values[id + "_status"] ?? "";
  const itemRemarks = (id: string) => values[id + "_remarks"] ?? "";

  const headerField = (label: string, id: string, width: number) => {
    const value = fieldValue(id);
    return (
      <div style={{ marginBottom: 3 }}>
        <span style={{ fontWeight: 600, whiteSpace: "nowrap" }}>{label}:</span>
        {preview ? (
          <span style={{ width, display: "inline-block", borderBottom: "1px solid #000" }}>{value || "—"}</span>
        ) : (
          <input id={id} type="text" value={value} onChange={(e) => handle(id, e.target.value)} style={{ ...inp, width }} />
        )}
      </div>
    );
  };

  const footerField = (label: string, id: string, width: number) => {
    const value = fieldValue(id);
    return (
      <div style={{ gap: 2 }}>
        <div style={{ fontWeight: 600, whiteSpace: "nowrap" }}>{label}:</div>
        {preview ? (
          <span style={{ width, borderBottom: "1px solid #000", display: "inline-block" }}>{value || "—"}</span>
        ) : (
          <input id={id} type="text" value={value} onChange={(e) => handle(id, e.target.value)} style={{ ...inp, width }} />
        )}
      </div>
    );
  };

  return (
    <div className="vehicle-checklist-form" style={{ background: "#fff", padding: "10mm 12mm", fontFamily: "Times New Roman, Times, serif", color: "#000" }}>
      {/* Letterhead */}
      <div style={{ display: "flex", alignItems: "flex-start", gap: 10, paddingBottom: 10, marginBottom: 6 }}>
        <div style={{ position: "relative", width: 44, height: 44 }}>
          <img src={panelco3Logo} alt="PANELCO III" style={{ width: 44, height: 44, objectFit: "contain", display: "block" }} />
          <div style={{ position: "absolute", top: 0, left: 0, width: 44, height: 44, border: "2px solid #1a3a5c", borderRadius: "50%", boxSizing: "border-box", pointerEvents: "none" }} />
        </div>
        <div style={{ display: "flex", flexDirection: "column", gap: 1 }}>
          <div style={{ fontSize: 13, fontWeight: 800, letterSpacing: ".5px", lineHeight: 1.15, color: "#1a6e3a", textTransform: "uppercase" }}>Panelco III</div>
          <div style={{ fontSize: 7.5, fontWeight: 700, letterSpacing: ".3px", lineHeight: 1.2, color: "#000" }}>PANGASINAN III ELECTRIC COOPERATIVE, INC.</div>
          <div style={{ fontSize: 6.5, color: "#334155", lineHeight: 1.2 }}>Nancayasan, Urdaneta City, Pangasinan</div>
          <div style={{ fontSize: 6.5, color: "#334155", lineHeight: 1.2 }}>CDA Reg. No. 9520-01008918</div>
        </div>
        <div style={{ flex: 1, height: 20, background: "linear-gradient(90deg, transparent, #b7e4c7 60%, #1a6e3a 100%)", borderRadius: 4 }} />
      </div>

      {/* Title */}
      <div style={{ textAlign: "center", fontSize: 13, fontWeight: 800, letterSpacing: 1, textTransform: "uppercase", margin: "6px 0 10px 0", color: "#000" }}>Daily Vehicle Inspection Checklist</div>

      {/* Header info fields */}
      <div style={{ fontSize: 9, marginBottom: 12 }}>
        {headerField("PLATE NO./BODY NO", "plate_no", 140)}
        {headerField("DATE AND TIME DISPATCHED", "date_time_dispatched", 220)}
        {headerField("DRIVER'S NAME", "driver_name", 200)}
        {headerField("CELL PHONE NUMBER", "cellphone_number", 150)}
        {!preview && (
          <>
            <div style={{ display: "flex", gap: 16, marginBottom: 3 }}>
              {footerField("KMAGE", "kmage", 100)}
              {footerField("TIME DISPATCHED", "time_dispatched", 120)}
            </div>
            <div style={{ marginBottom: 10 }}>
              {footerField("CAR WASHED", "car_washed", 100)}
              {footerField("REMARKS", "remarks", 140)}
            </div>
          </>
        )}
      </div>

      {/* Instruction */}
      <div style={{ fontSize: 8, lineHeight: 1.25, marginBottom: 10, padding: "0 2px" }}>
        <b>Instruction:</b> Check V if the item is in good/operational condition and X if defective, damaged, missing, or requires attention. Indicate details under Remarks / Defects Noted.
      </div>


      {/* Checklist table */}
      <div style={{ border: "none" }}>
        <table style={{ width: "100%", borderCollapse: "collapse", fontSize: 8 }}>
          <thead>
            <tr style={{ borderBottom: "none" }}>
              <th style={{ border: "none", padding: "2px 3px", fontWeight: 700, textAlign: "center", fontSize: 8, width: "4%" }}>#</th>
              <th style={{ border: "none", padding: "2px 3px", fontWeight: 700, textAlign: "left", fontSize: 8, width: "46%" }}>PARTS AND ACCESSORIES</th>
              <th style={{ border: "none", padding: "2px 3px", fontWeight: 700, textAlign: "center", fontSize: 8, width: "14%" }}>STATUS (/ \ X)</th>
              <th style={{ border: "none", padding: "2px 3px", fontWeight: 700, textAlign: "left", fontSize: 8, width: "36%" }}>REMARKS</th>
            </tr>
          </thead>
          <tbody>
            {CHECKLIST_ITEMS.map((item) => (
              <tr key={item.id} style={{ height: 14, borderBottom: "none" }}>
                <td style={{ border: "none", padding: "1px 3px", fontSize: 8, fontWeight: 700, textAlign: "center" }}>{item.no != null ? `${item.no}.` : ""}</td>
                <td style={{ border: "none", padding: "1px 3px", fontSize: 7.5 }}>{item.label}</td>
                <td style={{ border: "none", padding: "1px 3px", textAlign: "center" }}>
                  {item.id === "item_26" ? (
                    <span style={{ fontSize: 8, color: "#666" }}>&nbsp;</span>
                  ) : preview ? (
                    <span>{itemStatus(item.id) === "V" ? "✓" : itemStatus(item.id) === "X" ? "X" : "—"}</span>
                  ) : (
                    <div style={{ display: "flex", gap: 2, justifyContent: "center" }}>
                      <button
                        type="button"
                        className="vc-status-button"
                        onClick={() => handle(item.id + "_status", "V")}
                        style={{
                          width: 22,
                          height: 22,
                          borderRadius: "50%",
                          border: itemStatus(item.id) === "V" ? "1.4px solid #166534" : "0.6px solid #000",
                          fontSize: 10,
                          fontWeight: 800,
                          color: itemStatus(item.id) === "V" ? "#fff" : "#22c55e",
                          background: itemStatus(item.id) === "V" ? "#22c55e" : "transparent",
                          cursor: "pointer",
                          padding: 0,
                          outline: "none",
                          display: "flex",
                          alignItems: "center",
                          justifyContent: "center",
                          lineHeight: 1,
                        }}
                      >
                        ✓
                      </button>
                      <button
                        type="button"
                        className="vc-status-button"
                        onClick={() => handle(item.id + "_status", "X")}
                        style={{
                          width: 22,
                          height: 22,
                          borderRadius: "50%",
                          border: itemStatus(item.id) === "X" ? "1.4px solid #991b1b" : "0.6px solid #000",
                          fontSize: 10,
                          fontWeight: 800,
                          color: itemStatus(item.id) === "X" ? "#fff" : "#ef4444",
                          background: itemStatus(item.id) === "X" ? "#ef4444" : "transparent",
                          cursor: "pointer",
                          padding: 0,
                          outline: "none",
                          display: "flex",
                          alignItems: "center",
                          justifyContent: "center",
                          lineHeight: 1,
                        }}
                      >
                        X
                      </button>
                    </div>
                  )}
                </td>
                <td style={{ border: "none", padding: "1px 3px" }}>
                  {item.id === "item_26" ? (
                    <span style={{ fontSize: 8, color: "#666" }}>&nbsp;</span>
                  ) : preview ? (
                    <span style={{ fontSize: 7.5, color: "#000" }}>{itemRemarks(item.id) || "—"}</span>
                  ) : (
                    <input
                      id={item.id + "_remarks"}
                      type="text"
                      value={itemRemarks(item.id)}
                      onChange={(e) => handle(item.id + "_remarks", e.target.value)}
                      style={{ width: "100%", border: "none", background: "transparent", fontFamily: "Times New Roman, Times, serif", fontSize: 7.5, padding: "0 2px", outline: "none" }}
                    />
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {/* Footer fields */}
      {preview ? (
        <>
          <div style={{ display: "flex", justifyContent: "space-between", marginTop: 12, fontSize: 8 }}>
            <div style={{ width: "48%", display: "flex", flexDirection: "column", gap: 2 }}>
              {footerField("KMAGE", "kmage", 80)}
              {footerField("TIME DISPATCHED", "time_dispatched", 120)}
              {footerField("CAR WASHED", "car_washed", 100)}
            </div>
            <div style={{ width: "48%", display: "flex", flexDirection: "column", gap: 2 }}>
              {footerField("KMAGE", "kmage", 80)}
              {footerField("TIME DISPATCHED", "time_dispatched", 120)}
              {footerField("REMARKS", "remarks", 140)}
            </div>
          </div>
          <div style={{ display: "flex", justifyContent: "space-between", marginTop: 14, fontSize: 8 }}>
            <div style={{ width: "48%", display: "flex", flexDirection: "column" }}>
              <div style={{ fontWeight: 600, whiteSpace: "nowrap", marginBottom: 2 }}>CHECKED:</div>
              <span style={{ width: 160, borderBottom: "1px solid #000", display: "inline-block" }}>{fieldValue("checked_by") || "—"}</span>
              <div style={{ fontSize: 7, color: "#334155", textAlign: "center", marginTop: 1, lineHeight: 1.1, fontWeight: 700 }}>Signature over printed name / Designation / Date</div>
            </div>
            <div style={{ width: "48%", display: "flex", flexDirection: "column" }}>
              <div style={{ fontWeight: 600, whiteSpace: "nowrap", marginBottom: 2 }}>APPROVED:</div>
              <span style={{ width: 160, borderBottom: "1px solid #000", display: "inline-block" }}>{fieldValue("approved_by") || "—"}</span>
              <div style={{ fontSize: 7, color: "#334155", textAlign: "center", marginTop: 1, lineHeight: 1.1, fontWeight: 700 }}>Signature over printed name / Designation / Date</div>
            </div>
          </div>
        </>
      ) : (
        <>
          <div style={{ display: "flex", justifyContent: "space-between", marginTop: 12, fontSize: 8 }}>
            <div style={{ width: "48%", display: "flex", flexDirection: "column", gap: 2 }}>
              {footerField("KMAGE", "kmage", 80)}
              {footerField("TIME DISPATCHED", "time_dispatched", 120)}
              {footerField("CAR WASHED", "car_washed", 100)}
            </div>
            <div style={{ width: "48%", display: "flex", flexDirection: "column", gap: 2 }}>
              {footerField("KMAGE", "kmage", 80)}
              {footerField("TIME DISPATCHED", "time_dispatched", 120)}
              {footerField("REMARKS", "remarks", 140)}
            </div>
          </div>
          <div style={{ display: "flex", justifyContent: "space-between", marginTop: 14, fontSize: 8 }}>
            <div style={{ width: "48%", display: "flex", flexDirection: "column" }}>
              <div style={{ fontWeight: 600, whiteSpace: "nowrap", marginBottom: 2 }}>CHECKED:</div>
              <input id="checked_by" type="text" value={fieldValue("checked_by")} onChange={(e) => handle("checked_by", e.target.value)} style={{ ...inp, width: 160 }} />
              <div style={{ fontSize: 7, color: "#334155", textAlign: "center", marginTop: 1, lineHeight: 1.1, fontWeight: 700 }}>Signature over printed name / Designation / Date</div>
            </div>
            <div style={{ width: "48%", display: "flex", flexDirection: "column" }}>
              <div style={{ fontWeight: 600, whiteSpace: "nowrap", marginBottom: 2 }}>APPROVED:</div>
              <input id="approved_by" type="text" value={fieldValue("approved_by")} onChange={(e) => handle("approved_by", e.target.value)} style={{ ...inp, width: 160 }} />
              <div style={{ fontSize: 7, color: "#334155", textAlign: "center", marginTop: 1, lineHeight: 1.1, fontWeight: 700 }}>Signature over printed name / Designation / Date</div>
            </div>
          </div>
        </>
      )}

      {/* Notes */}
      <div style={{ marginTop: 14, fontSize: 7.5, lineHeight: 1.3, color: "#000" }}>
        <div style={{ fontWeight: 700, fontSize: 8, marginBottom: 2 }}>Note:</div>
        <ol style={{ margin: 0, paddingLeft: 14 }}>
          <li>Please observe cleanliness at all times especially upon returning the vehicle</li>
          <li>For damage incurred an incident report with supporting documents should be completed at the time of the incident regardless of the degree level of damage.</li>
        </ol>
      </div>
    </div>
  );
}
