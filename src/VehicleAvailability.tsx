import { useEffect, useState } from "react";
import {
  ArrowRight,
  Car,
  Check,
  CheckCircle2,
  ChevronDown,
  Fuel,
  Gauge,
  Search,
  SlidersHorizontal,
} from "lucide-react";
import TripTicketForm from "./TripTicketForm";
import VehicleChecklistDocument, { CHECKLIST_ITEMS } from "./VehicleChecklistDocument";
import { getSyncedNow } from "./timeSync";
import VehicleFourView from "./components/VehicleFourView";

const vehicles = [
  {
    name: "Toyota Hilux",
    plate: "NBO 4831",
    type: "Pickup Truck",
    status: "Available",
    distance: "—",
    image: "TH",
  },
  {
    name: "Toyota Hiace",
    plate: "NCR 7218",
    type: "Passenger Van",
    status: "Available",
    distance: "—",
    image: "TH",
  },
  {
    name: "Toyota Innova",
    plate: "NCP 5271",
    type: "MPV",
    status: "Available",
    distance: "—",
    image: "TI",
  },
  {
    name: "Mitsubishi Montero",
    plate: "NIA 3056",
    type: "SUV",
    status: "Currently In Use",
    distance: "—",
    image: "MM",
  },
];

export default function VehicleAvailability() {
  const [step, setStep] = useState(0);
  const [selected, setSelected] = useState<string | null>(null);
  const [selectedDate, setSelectedDate] = useState<number | null>(null);
  const [departureDate, setDepartureDate] = useState<number | null>(null);
  const [returnDate, setReturnDate] = useState<number | null>(null);
  const [selectedDates, setSelectedDates] = useState<number[]>([]);
  const [departureTime, setDepartureTime] = useState("07:30");
  const [returnTime, setReturnTime] = useState("17:00");
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [docPage, setDocPage] = useState(0);
  const [docPrepared, setDocPrepared] = useState(false);
  const [docModal, setDocModal] = useState<null | "preview" | "prepare">(null);
  const [docFields, setDocFields] = useState({
    driver_name: "",
    date: "",
    destination: "",
    vehicle: selected ?? "",
    purpose: "",
    passengers: "",
  });
  const [checklistPrepared, setChecklistPrepared] = useState(false);
  const [checklistPreviewOpen, setChecklistPreviewOpen] = useState(false);
  const [printAllOpen, setPrintAllOpen] = useState(false);
  const [checklistFields, setChecklistFields] = useState({
    plate_no: "",
    date_time_dispatched: "",
    driver_name: "",
    cellphone_number: "",
  });
  const [checklistStatuses, setChecklistStatuses] = useState<Record<string, string>>({});
  const [checklistRemarks, setChecklistRemarks] = useState<Record<string, string>>({});
  const [checklistDocData, setChecklistDocData] = useState<Record<string, string>>({});


  const manilaNow = new Date(
    getSyncedNow().toLocaleString("en-US", { timeZone: "Asia/Manila" }),
  );
  const calYear = manilaNow.getFullYear();
  const calMonth = manilaNow.getMonth();
  const calMonthName = manilaNow.toLocaleString("en-US", { month: "long" });
  const daysInMonth = new Date(calYear, calMonth + 1, 0).getDate();
  const firstDayOffset = new Date(calYear, calMonth, 1).getDay();

  const [search, setSearch] = useState("");
  useEffect(() => {
    setDocFields((prev) => ({ ...prev, vehicle: selected ?? prev.vehicle }));
  }, [selected]);
  useEffect(() => {
    setDocFields((prev) => ({
      ...prev,
      date: `${calMonthName} ${manilaNow.getDate()}, ${calYear}`,
    }));
  }, []);
  useEffect(() => {
    if (selectedDates.length) {
      setDepartureDate(selectedDates[0]);
      setReturnDate(selectedDates[selectedDates.length - 1]);
      setSelectedDate(selectedDates[selectedDates.length - 1]);
    } else {
      setDepartureDate(null);
      setReturnDate(null);
      setSelectedDate(null);
    }
  }, [selectedDates]);
  const filtered = vehicles.filter(
    (v) =>
      v.name.toLowerCase().includes(search.toLowerCase()) ||
      v.plate.toLowerCase().includes(search.toLowerCase()),
  );

  const selectVehicle = (name: string, status: string) => {
    if (status !== "Available") return;
    setSelected(name);
    setStep(1);
  };
  const formatTime = (t: string) => {
    const [h, m] = t.split(":").map(Number);
    const ampm = h >= 12 ? "PM" : "AM";
    const hh = h % 12 || 12;
    return `${hh}:${String(m).padStart(2, "0")} ${ampm}`;
  };

  return (
    <>
      <div className="wizard-strip">
        {["Select vehicle", "Set schedule", "Trip documents", "Review & print"].map((s, i) => (
          <div className={i === step ? "active" : i < step ? "done" : ""} key={s}>
            <span>{i < step ? <Check size={15} /> : i + 1}</span>
            <p>
              <small>STEP 0{i + 1}</small>
              <b>{s}</b>
            </p>
          </div>
        ))}
      </div>

      {step === 0 && (
        <section className="panel content-panel fade-in">
          <div className="content-title">
            <div>
              <span className="panel-eyebrow">Step 1 of 4</span>
              <h2>Choose a vehicle</h2>
              <p>Find the right available vehicle for your upcoming trip.</p>
            </div>
            <div className="availability-count">
              <CheckCircle2 />
              <span>
                <b>24 vehicles</b>
                <small>available today</small>
              </span>
            </div>
          </div>
          <div className="toolbar">
            <div className="search-field">
              <Search size={17} />
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Search vehicle or plate number..."
              />
            </div>
            <button>
              <SlidersHorizontal size={16} /> All departments <ChevronDown size={14} />
            </button>
            <button>
              Vehicle type <ChevronDown size={14} />
            </button>
          </div>
          <div className="vehicle-cards">
            {filtered.map((v) => (
              <button
                className={`vehicle-card ${selected === v.name ? "selected" : ""}`}
                onClick={() => selectVehicle(v.name, v.status)}
                key={v.plate}
                disabled={v.status !== "Available"}
              >
                <div className="vehicle-card-visual">
                  <span>{v.image}</span>
                  <i className={`status status--${v.status.toLowerCase().replace(" ", "-")}`}>
                    {v.status}
                  </i>
                </div>
                <div className="vehicle-card-info">
                  <span>{v.type}</span>
                  <h3>{v.name}</h3>
                  <p>{v.plate}</p>
                  <div>
                    <small>
                      <Gauge size={14} /> {v.distance}
                    </small>
                    <small>
                      <Fuel size={14} /> Diesel
                    </small>
                  </div>
                </div>
                <i className="selection-check">
                  {selected === v.name ? <Check size={14} /> : null}
                </i>
              </button>
            ))}
          </div>
        </section>
      )}

      {step === 1 && (
        <section className="panel content-panel fade-in">
          <div className="content-title">
            <div>
              <span className="panel-eyebrow">Step 2 of 4</span>
              <h2>Set schedule</h2>
              <p>
                Schedule your trip for <b>{selected}</b>.
              </p>
            </div>
          </div>
          <div className="mini-calendar" style={{ marginBottom: 16 }}>
            <div className="calendar-head">
              <div>
                <strong>{calMonthName} {calYear}</strong>
                <span>Vehicle availability</span>
              </div>
              <div className="calendar-legend">
                <span><i className="available" /> Available</span>
                <span><i className="reserved" /> Reserved</span>
                <span><i className="maintenance" /> Under maintenance</span>
                <span><i className="unavailable" /> Unavailable</span>
              </div>
            </div>
            <div className="calendar-grid weekday">
              {["S", "M", "T", "W", "T", "F", "S"].map((d, i) => (
                <span key={i}>{d}</span>
              ))}
            </div>
            <div className="calendar-grid">
              {[...Array(firstDayOffset).fill(null), ...Array.from({ length: daysInMonth }, (_, i) => i + 1)].map((d, idx) => {
                if (d === null) {
                  return <span key={`empty-${idx}`} style={{ background: "transparent", border: "none" }} />;
                }
                const isReserved = [12, 13, 20].includes(d);
                const isMaintenance = [7, 8].includes(d);
                const isUnavailable = [14, 15, 21, 22, 28, 29].includes(d);
                const isAvailable = !isReserved && !isMaintenance && !isUnavailable;
                const isSelected = selectedDates.includes(d);
                const isDeparture = selectedDates.length > 0 && selectedDates[0] === d;
                const isReturn = selectedDates.length > 1 && selectedDates[selectedDates.length - 1] === d;
                return (
                  <button
                    key={d}
                    type="button"
                    disabled={!isAvailable}
                    onClick={() => {
                      if (!isAvailable) return;
                      setSelectedDates((prev) =>
                        prev.includes(d) ? prev.filter((x) => x !== d) : [...prev, d],
                      );
                    }}
                    className={`${isReserved ? "booked" : ""} ${isMaintenance ? "maintenance" : ""} ${isUnavailable ? "off" : ""} ${isSelected ? "selected-date" : ""} ${isDeparture ? "departure-date" : ""} ${isReturn ? "return-date" : ""}`}
                  >
                    {d}
                  </button>
                );
              })}
            </div>
            {selectedDate && (
              <p style={{ marginTop: 10, fontSize: 11, color: "var(--olive)", fontWeight: 700 }}>
                Selected available date: {calMonthName} {selectedDate}, {calYear}
              </p>
            )}
          </div>
          <div style={{ display: "flex", gap: 16, marginBottom: 12, flexWrap: "wrap" }}>
            <div style={{ flex: 1, minWidth: 140 }}>
              <small style={{ fontSize: 9, color: "var(--muted)", textTransform: "uppercase", letterSpacing: 1, fontWeight: 700 }}>Departure date</small>
              <div style={{ fontSize: 13, fontWeight: 700, color: "var(--ink)", marginTop: 2 }}>
                {departureDate ? `${calMonthName} ${departureDate}, ${calYear}` : "Select a date on the calendar"}
              </div>
            </div>
            <div style={{ flex: 1, minWidth: 140 }}>
              <small style={{ fontSize: 9, color: "var(--muted)", textTransform: "uppercase", letterSpacing: 1, fontWeight: 700 }}>Expected return date</small>
              <div style={{ fontSize: 13, fontWeight: 700, color: "var(--ink)", marginTop: 2 }}>
                {returnDate ? `${calMonthName} ${returnDate}, ${calYear}` : "Select a second date"}
              </div>
            </div>
          </div>
          <div className="form-grid" style={{ marginBottom: 16 }}>
            <label>
              <small style={{ fontSize: 9, color: "var(--muted)", textTransform: "uppercase", letterSpacing: 1, fontWeight: 700 }}>Departure time</small>
              <input type="time" value={departureTime} onChange={(e) => setDepartureTime(e.target.value)} style={{ fontWeight: 700 }} />
            </label>
            <label>
              <small style={{ fontSize: 9, color: "var(--muted)", textTransform: "uppercase", letterSpacing: 1, fontWeight: 700 }}>Expected return time</small>
              <input type="time" value={returnTime} onChange={(e) => setReturnTime(e.target.value)} style={{ fontWeight: 700 }} />
            </label>
          </div>
          <div className="panel-footer">
            <button className="button" onClick={() => setStep(0)}>
              Back
            </button>
            <button
              className="button button--primary"
              disabled={!departureDate || !returnDate}
              onClick={() => setConfirmOpen(true)}
            >
              Continue to documents <ArrowRight size={17} />
            </button>
          </div>
        </section>
      )}

      {step === 2 && docPage === 0 && (
        <section className="panel content-panel fade-in">
          <div className="content-title">
            <div>
              <span className="panel-eyebrow">Step 3 of 4</span>
              <h2>Trip documents</h2>
              <p>Prepare, preview, and print the Daily Driver's Trip Ticket.</p>
            </div>
          </div>
          <div
            style={{
              border: "1px solid var(--line)",
              borderRadius: 10,
              padding: 16,
              background: "#f7f8f4",
              display: "flex",
              alignItems: "center",
              gap: 14,
              flexWrap: "wrap",
            }}
          >
            <div style={{ flex: 1, minWidth: 220 }}>
              <span style={{ fontSize: 9, color: "var(--muted)", textTransform: "uppercase", letterSpacing: 1, fontWeight: 700 }}>
                Document 1
              </span>
              <h3 style={{ margin: "4px 0", fontSize: 14, color: "var(--ink)" }}>Daily Driver's Trip Ticket</h3>
              <p style={{ margin: 0, fontSize: 11, color: "var(--muted)" }}>
                
              </p>
            </div>
            <span
              style={{
                fontSize: 10,
                fontWeight: 700,
                color: docPrepared ? "#166534" : "#8a5f09",
                background: docPrepared ? "#dcfce7" : "#fff3dd",
                padding: "4px 10px",
                borderRadius: 999,
              }}
            >
              {docPrepared ? "Ready to print" : "Draft"}
            </span>
            <div style={{ display: "flex", gap: 8 }}>
              <button
                className="button"
                onClick={() => {
                  for (const [key, value] of Object.entries(docFields)) {
                    if (value) localStorage.setItem("ddtt_" + key, value);
                    else localStorage.removeItem("ddtt_" + key);
                  }
                  setDocModal("preview");
                }}
              >
                Preview
              </button>
            </div>
          </div>
          <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: "10px 16px", marginTop: 16 }}>
            {[
              ["Driver's name", "driver_name"],
              ["Date", "date"],
              ["Destination", "destination"],
              ["Vehicle", "vehicle"],
              ["Purpose / Travel", "purpose"],
              ["Passenger/s", "passengers"],
            ].map(([label, key]) => (
              <label key={key} style={{ display: "flex", flexDirection: "column", gap: 4, fontSize: 11, fontWeight: 600, color: "var(--ink)" }}>
                {label}
                <input
                  value={docFields[key as keyof typeof docFields]}
                  onChange={(e) =>
                    setDocFields((prev) => ({ ...prev, [key]: e.target.value }))
                  }
                  style={{ padding: "8px 10px", border: "1px solid var(--line)", borderRadius: 8, fontSize: 12 }}
                />
              </label>
            ))}
          </div>
          <div style={{ display: "flex", justifyContent: "flex-end", marginTop: 12 }}>

            <button
              className="button button--primary"
              disabled={!docFields.driver_name || !docFields.date || !docFields.destination || !docFields.vehicle || !docFields.purpose || !docFields.passengers}
              onClick={() => {
                for (const [key, value] of Object.entries(docFields)) {
                  if (value) localStorage.setItem("ddtt_" + key, value);
                  else localStorage.removeItem("ddtt_" + key);
                }
                setDocPrepared(true);
              }}
            >
              Save document
            </button>
          </div>
          <div className="panel-footer" style={{ marginTop: 16 }}>
            <button className="button" onClick={() => setStep(1)}>
              Back
            </button>
            <button
              className="button button--primary"
              disabled={!docPrepared}
              onClick={() => setDocPage(1)}
            >
              NEXT <ArrowRight size={17} />
            </button>
          </div>
        </section>
      )}
      {step === 2 && docPage === 1 && (
        <section className="panel content-panel fade-in">
          <div className="content-title">
            <div>
              <span className="panel-eyebrow">Step 3 of 4</span>
              <h2>Trip documents</h2>
              <p>Fill in the vehicle inspection details below, then preview the document.</p>
            </div>
          </div>
          <div
            style={{
              border: "1px solid var(--line)",
              borderRadius: 10,
              padding: 16,
              background: "#f7f8f4",
              display: "flex",
              alignItems: "center",
              gap: 14,
              flexWrap: "wrap",
            }}
          >
            <div style={{ flex: 1, minWidth: 220 }}>
              <span style={{ fontSize: 9, color: "var(--muted)", textTransform: "uppercase", letterSpacing: 1, fontWeight: 700 }}>
                Document 2
              </span>
              <h3 style={{ margin: "4px 0", fontSize: 14, color: "var(--ink)" }}>Daily Vehicle Inspection Checklist</h3>
              <p style={{ margin: 0, fontSize: 11, color: "var(--muted)" }}>
                26-item vehicle inspection with V/X status and remarks.
              </p>
            </div>
            <span
              style={{
                fontSize: 10,
                fontWeight: 700,
                color: checklistPrepared ? "#166534" : "#8a5f09",
                background: checklistPrepared ? "#dcfce7" : "#fff3dd",
                padding: "4px 10px",
                borderRadius: 999,
              }}
            >
              {checklistPrepared ? "Ready" : "Draft"}
            </span>
            <div style={{ display: "flex", gap: 8 }}>
              <button
                className="button"
                onClick={() => {
                  const defaults: Record<string, string> = { ...checklistFields };
                  for (const item of CHECKLIST_ITEMS) {
                    defaults[item.id + "_status"] = checklistStatuses[item.id] ?? "";
                    defaults[item.id + "_remarks"] = checklistRemarks[item.id] ?? "";
                  }
                  setChecklistDocData(defaults);
                  setChecklistPreviewOpen(true);
                }}
              >
                Preview
              </button>
            </div>
          </div>
          <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: "10px 16px", marginTop: 16 }}>
            {[
              ["Plate no./Body no.", "plate_no"],
              ["Date and time dispatched", "date_time_dispatched"],
              ["Driver's name", "driver_name"],
              ["Cellphone number", "cellphone_number"],
            ].map(([label, key]) => (
              <label key={key} style={{ display: "flex", flexDirection: "column", gap: 4, fontSize: 11, fontWeight: 600, color: "var(--ink)" }}>
                {label}
                <input
                  value={checklistFields[key as keyof typeof checklistFields]}
                  onChange={(e) =>
                    setChecklistFields((prev) => ({ ...prev, [key]: e.target.value }))
                  }
                  style={{ padding: "8px 10px", border: "1px solid var(--line)", borderRadius: 8, fontSize: 12 }}
                />
              </label>
            ))}
          </div>
          <div style={{ marginTop: 20 }}>
            <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "6px 0", fontSize: 9, fontWeight: 700, textTransform: "uppercase", letterSpacing: 1, color: "var(--muted)", borderBottom: "2px solid var(--line)", marginBottom: 10 }}>
              <span style={{ minWidth: 200 }}>Part / Accessory</span>
              <span style={{ minWidth: 70, textAlign: "center" }}>Status (V/X)</span>
              <span style={{ flex: 1 }}>Remarks / Defects Noted</span>
            </div>
            {CHECKLIST_ITEMS.map((item) => (
              <div
                key={item.id}
                style={{
                  display: "flex",
                  alignItems: "center",
                  gap: 12,
                  padding: "10px 0",
                  borderBottom: "1px solid var(--line)",
                  fontSize: 11,
                }}
              >
                <span style={{ minWidth: 200, color: "var(--ink)", fontSize: 11 }}>
                  {item.no != null ? `${item.no}.` : ""} {item.label}
                </span>
                {item.id === "item_26" ? null : (
                  <div
                    style={{
                      display: "flex",
                      gap: 6,
                      alignItems: "center",
                      minWidth: 70,
                      justifyContent: "center",
                    }}
                  >
                    <button
                      type="button"
                      onClick={() => setChecklistStatuses((prev) => ({ ...prev, [item.id]: "V" }))}
                      style={{
                        width: 24,
                        height: 24,
                        borderRadius: "50%",
                        border: checklistStatuses[item.id] === "V" ? "1.4px solid #166534" : "0.6px solid #000",
                        fontSize: 9,
                        fontWeight: 800,
                        color: checklistStatuses[item.id] === "V" ? "#fff" : "#22c55e",
                        background: checklistStatuses[item.id] === "V" ? "#22c55e" : "transparent",
                        cursor: "pointer",
                        display: "flex",
                        alignItems: "center",
                        justifyContent: "center",
                      }}
                    >
                      ✓
                    </button>
                    <button
                      type="button"
                      onClick={() => setChecklistStatuses((prev) => ({ ...prev, [item.id]: "X" }))}
                      style={{
                        width: 24,
                        height: 24,
                        borderRadius: "50%",
                        border: checklistStatuses[item.id] === "X" ? "1.4px solid #991b1b" : "0.6px solid #000",
                        fontSize: 9,
                        fontWeight: 800,
                        color: checklistStatuses[item.id] === "X" ? "#fff" : "#ef4444",
                        background: checklistStatuses[item.id] === "X" ? "#ef4444" : "transparent",
                        cursor: "pointer",
                        display: "flex",
                        alignItems: "center",
                        justifyContent: "center",
                      }}
                    >
                      X
                    </button>
                  </div>
                )}
                {item.id !== "item_26" && (
                  <input
                    placeholder="Remarks / defects noted"
                    value={checklistRemarks[item.id] ?? ""}
                    onChange={(e) =>
                      setChecklistRemarks((prev) => ({ ...prev, [item.id]: e.target.value }))
                    }
                    style={{ flex: 1, padding: "4px 8px", border: "1px solid var(--line)", borderRadius: 6, fontSize: 11 }}
                  />
                )}
              </div>
            ))}
          </div>
          <div style={{ display: "flex", justifyContent: "flex-end", marginTop: 12 }}>
            <button
              className="button button--primary"
              disabled={!checklistFields.plate_no || !checklistFields.date_time_dispatched || !checklistFields.driver_name}
              onClick={() => {
                const defaults: Record<string, string> = { ...checklistFields };
                for (const item of CHECKLIST_ITEMS) {
                  defaults[item.id + "_status"] = checklistStatuses[item.id] ?? "";
                  defaults[item.id + "_remarks"] = checklistRemarks[item.id] ?? "";
                }
                setChecklistDocData(defaults);
                setChecklistPrepared(true);
              }}
            >
              Save document
            </button>
          </div>
          <div className="panel-footer" style={{ marginTop: 16 }}>
            <button className="button" onClick={() => setDocPage(0)}>
              Back
            </button>
            <button
              className="button button--primary"
              disabled={!checklistFields.plate_no || !checklistFields.date_time_dispatched || !checklistFields.driver_name}
              onClick={() => setDocPage(2)}
            >
              Next <ArrowRight size={17} />
            </button>
          </div>
        </section>
      )}
      {step === 2 && docPage === 2 && (
        <section className="panel content-panel fade-in">
          <div className="content-title">
            <div>
              <span className="panel-eyebrow">Step 3 of 4</span>
              <h2>Vehicle 4-view inspection</h2>
              <p>Confirm the vehicle condition from all angles before printing.</p>
            </div>
          </div>
          <div style={{ marginTop: 12 }}>
            {selected && (selected.toLowerCase().includes("innova") || selected.toLowerCase().includes("hiace")) ? (
              <VehicleFourView
                vehicleModel={selected ?? undefined}
                vehiclePlate={vehicles.find((v) => v.name === selected)?.plate}
              />
            ) : (
              <div style={{ padding: 16, color: "var(--muted)", fontSize: 12 }}>
                Select a Toyota Innova or Toyota HiAce to view the 4-view inspection.
              </div>
            )}
          </div>
          <div className="panel-footer" style={{ marginTop: 16 }}>
            <button className="button" onClick={() => setDocPage(1)}>
              Back
            </button>
            <button className="button button--primary" onClick={() => setStep(3)}>
              Review & print <ArrowRight size={17} />
            </button>
          </div>
        </section>
      )}
      {docModal && (
        <div
          style={{
            position: "fixed",
            inset: 0,
            background: "rgba(0,0,0,.45)",
            display: "grid",
            placeItems: "center",
            zIndex: 200,
            padding: 16,
          }}
          onClick={() => setDocModal(null)}
        >
          <div
            style={{
              background: "#fff",
              borderRadius: 12,
              width: "100%",
              maxWidth: 900,
              maxHeight: "90vh",
              overflow: "auto",
              padding: 20,
            }}
            onClick={(e) => e.stopPropagation()}
          >
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 12 }}>
              <h3 style={{ margin: 0, fontSize: 16 }}>
                {docModal === "prepare" ? "Prepare trip ticket" : "Preview trip ticket"}
              </h3>
              <button className="button" onClick={() => setDocModal(null)}>
                Close
              </button>
            </div>
            <TripTicketForm defaults={docFields} />
            {docModal === "prepare" && (
              <div style={{ display: "flex", justifyContent: "flex-end", gap: 8, marginTop: 12 }}>
                <button className="button" onClick={() => setDocModal(null)}>
                  Cancel
                </button>
                <button
                  className="button button--primary"
                  onClick={() => {
                    setDocPrepared(true);
                    setDocModal(null);
                  }}
                >
                  Save document
                </button>
              </div>
            )}
          </div>
        </div>
      )}

      {checklistPreviewOpen && (
        <div
          style={{
            position: "fixed",
            inset: 0,
            background: "rgba(0,0,0,.45)",
            display: "grid",
            placeItems: "center",
            zIndex: 200,
            padding: 16,
          }}
          onClick={() => setChecklistPreviewOpen(false)}
        >
          <div
            style={{
              background: "#fff",
              borderRadius: 12,
              width: "100%",
              maxWidth: 900,
              maxHeight: "90vh",
              overflow: "auto",
              padding: 20,
            }}
            onClick={(e) => e.stopPropagation()}
          >
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 12 }}>
              <h3 style={{ margin: 0, fontSize: 16 }}>
                Preview daily vehicle inspection checklist
              </h3>
              <button className="button" onClick={() => setChecklistPreviewOpen(false)}>
                Close
              </button>
            </div>
            <VehicleChecklistDocument preview defaults={checklistDocData} />
          </div>
        </div>
      )}

      {step === 3 && (
        <section className="panel content-panel fade-in">
          <div className="content-title">
            <div>
              <span className="panel-eyebrow">Step 4 of 4</span>
              <h2>Review & print</h2>
              <p>Confirm the reservation for <b>{selected}</b>.</p>
            </div>
          </div>
          <div className="panel-footer">
            <button className="button" onClick={() => setStep(2)}>
              Back
            </button>
            <div style={{ display: "flex", gap: 8, flexWrap: "wrap" }}>
              <button className="button" onClick={() => setPrintAllOpen(true)}>
                Preview all documents
              </button>
              <button className="button" onClick={() => setPrintAllOpen(true)}>
                Print all documents
              </button>
              <button className="button button--primary">
                Submit & create record <ArrowRight size={17} />
              </button>
            </div>
          </div>
        </section>
      )}
      {printAllOpen && (
        <div
          style={{
            position: "fixed",
            inset: 0,
            background: "rgba(0,0,0,.45)",
            display: "grid",
            placeItems: "center",
            zIndex: 200,
            padding: 16,
          }}
          onClick={() => setPrintAllOpen(false)}
        >
          <div
            style={{
              background: "#fff",
              borderRadius: 12,
              width: "100%",
              maxWidth: 900,
              maxHeight: "90vh",
              overflow: "auto",
              padding: 20,
            }}
            onClick={(e) => e.stopPropagation()}
          >
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 12 }}>
              <h3 style={{ margin: 0, fontSize: 16 }}>Print all documents</h3>
              <button className="button" onClick={() => setPrintAllOpen(false)}>
                Close
              </button>
            </div>
            <div className="print-all-docs">
              <TripTicketForm defaults={docFields} />
              <div style={{ pageBreakAfter: "always" }} />
              <div style={{ marginTop: 16 }}>
                <VehicleFourView
                  vehicleModel={selected ?? undefined}
                  vehiclePlate={vehicles.find((v) => v.name === selected)?.plate}
                />
              </div>
              <div style={{ pageBreakAfter: "always" }} />
              <VehicleChecklistDocument preview defaults={checklistDocData} />
            </div>
            <div style={{ display: "flex", justifyContent: "flex-end", gap: 8, marginTop: 12 }}>
              <button className="button button--primary" onClick={() => window.print()}>
                Print
              </button>
            </div>
          </div>
        </div>
      )}
      {confirmOpen && (
        <div
          style={{
            position: "fixed",
            inset: 0,
            background: "rgba(0,0,0,.4)",
            display: "grid",
            placeItems: "center",
            zIndex: 100,
          }}
        >
          <div
            style={{
              background: "#fff",
              borderRadius: 12,
              padding: 24,
              maxWidth: 400,
              width: "90%",
            }}
          >
            <h3 style={{ fontSize: 16, marginBottom: 8 }}>Confirm dates</h3>
            <p style={{ fontSize: 12, color: "var(--muted)", marginBottom: 16 }}>
              Are you sure with the selected dates and times?
              <br />
              Departure:{" "}
              {departureDate ? (
                <b>{calMonthName} {departureDate}, {calYear} at {formatTime(departureTime)}</b>
              ) : (
                "not set"
              )}
              <br />
              Expected return:{" "}
              {returnDate ? (
                <b>{calMonthName} {returnDate}, {calYear} at {formatTime(returnTime)}</b>
              ) : (
                "not set"
              )}.
            </p>
            <div style={{ display: "flex", gap: 8, justifyContent: "flex-end" }}>
              <button className="button" onClick={() => setConfirmOpen(false)}>
                No
              </button>
              <button
                className="button button--primary"
                onClick={() => {
                  setConfirmOpen(false);
                  setStep(2);
                }}
              >
                Yes, continue
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
