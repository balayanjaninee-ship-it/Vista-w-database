import { useState } from "react";
import { MoreHorizontal, Plus, Search } from "lucide-react";
import { loadVehicles, addVehicle, type VehicleRecord } from "./lib/mockDb";

export default function VehicleManagement() {
  const [vehicles, setVehicles] = useState<VehicleRecord[]>(() => loadVehicles());
  const [search, setSearch] = useState("");
  const [typeFilter, setTypeFilter] = useState("All");
  const [departmentFilter, setDepartmentFilter] = useState("All");
  const [statusFilter, setStatusFilter] = useState("All");
  const [selected, setSelected] = useState<string | null>(null);
  const [showAdd, setShowAdd] = useState(false);
  const [newName, setNewName] = useState("");
  const [newPlate, setNewPlate] = useState("");
  const vehicleTypes = [...new Set(vehicles.map((v) => v.type))];
  const departments = ["Operations", "Engineering", "General Services", "Warehouse"];
  const allDepartments = ["Administration", "Engineering", "Operations", "Sales", "Logistics", "Safety & Compliance"];
  const lastService = ["12 Jun 2025", "03 Jun 2025", "28 May 2025", "In progress"];
  const filtered = vehicles.filter(
    (v) =>
      (v.name.toLowerCase().includes(search.toLowerCase()) ||
        v.plate.toLowerCase().includes(search.toLowerCase())) &&
      (typeFilter === "All" || v.type === typeFilter) &&
      (departmentFilter === "All" || v.department === departmentFilter) &&
      (statusFilter === "All" || v.status === statusFilter),
  );
  const selectedVehicle = vehicles.find((v) => v.plate === selected);

  const handleAdd = () => {
    if (!newName || !newPlate) return;
    addVehicle({ name: newName, plate: newPlate, type: vehicleTypes[0] || "Passenger Van", status: "Available", distance: "0 km", image: "VH", department: "Operations" });
    setVehicles(loadVehicles());
    setNewName("");
    setNewPlate("");
    setShowAdd(false);
  };

  return (
    <>
    <section className="panel content-panel">
      <div className="content-title">
        <div>
          <span className="panel-eyebrow">Fleet inventory</span>
          <h2>Vehicle management</h2>
          <p>Manage records, status, and maintenance history.</p>
        </div>
        <button className="button button--primary" onClick={() => setShowAdd(true)}>
          <Plus size={17} /> Add vehicle
        </button>
      </div>
      <div className="toolbar">
        <div className="search-field">
          <Search size={17} />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search fleet inventory..."
          />
        </div>
        <select
          value={typeFilter}
          onChange={(e) => setTypeFilter(e.target.value)}
          style={{ padding: "6px 10px", border: "1px solid var(--line)", borderRadius: 8, fontSize: 12 }}
        >
          <option>All</option>
          {vehicleTypes.map((t) => (
            <option key={t}>{t}</option>
          ))}
        </select>
        <select
          value={departmentFilter}
          onChange={(e) => setDepartmentFilter(e.target.value)}
          style={{ padding: "6px 10px", border: "1px solid var(--line)", borderRadius: 8, fontSize: 12 }}
        >
          <option>All</option>
          {allDepartments.map((d) => (
            <option key={d}>{d}</option>
          ))}
        </select>
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          style={{ padding: "6px 10px", border: "1px solid var(--line)", borderRadius: 8, fontSize: 12 }}
        >
          <option>All</option>
          <option>Available</option>
          <option>Reserved</option>
          <option>Currently In Use</option>
          <option>In Transit</option>
          <option>Maintenance</option>
        </select>

      </div>
      <div className="management-table table">
        <div className="table-head">
          <span>Vehicle</span>
          <span>Department</span>
          <span>Odometer</span>
          <span>Last service</span>
          <span>Status</span>
          <span />
        </div>
        {filtered.map((v, i) => (
          <div
            className="table-row"
            key={v.plate}
            onClick={() => setSelected(v.plate)}
            style={{ cursor: "pointer" }}
          >
            <span className="table-vehicle">
              <i>{v.image}</i>
              <p>
                <b>{v.name}</b>
                <small>
                  {v.plate} · {v.type}
                </small>
              </p>
            </span>
            <span>{departments[i % departments.length]}</span>
            <span>{v.distance}</span>
            <span>{lastService[i % lastService.length]}</span>
            <span>
              <i className={`status status--${v.status.toLowerCase().replace(" ", "-")}`}>
                {v.status}
              </i>
            </span>
            <button className="icon-button" onClick={(e) => { e.stopPropagation(); setSelected(v.plate); }}>
              <MoreHorizontal />
            </button>
          </div>
        ))}
      </div>
      {selectedVehicle && (
        <div
          style={{
            marginTop: 16,
            border: "1px solid var(--line)",
            borderRadius: 10,
            padding: 16,
            background: "#f7f8f4",
          }}
        >
          <h3 style={{ margin: "0 0 8px", fontSize: 14, color: "var(--ink)" }}>
            {selectedVehicle.name} — {selectedVehicle.plate}
          </h3>
          <p style={{ margin: 0, fontSize: 12, color: "var(--muted)" }}>
            Type: {selectedVehicle.type} · Status: {selectedVehicle.status}
          </p>
          <button
            className="button"
            style={{ marginTop: 8 }}
            onClick={() => setSelected(null)}
          >
            Close details
          </button>
        </div>
      )}
    </section>
    {showAdd && (
      <div style={{ position: "fixed", inset: 0, background: "rgba(0,0,0,.45)", display: "grid", placeItems: "center", zIndex: 200, padding: 16 }} onClick={() => setShowAdd(false)}>
        <div style={{ background: "#fff", borderRadius: 12, padding: 20, width: "100%", maxWidth: 400 }} onClick={(e) => e.stopPropagation()}>
          <h3 style={{ margin: "0 0 12px", fontSize: 16 }}>Add Vehicle</h3>
          <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
            <input value={newName} onChange={(e) => setNewName(e.target.value)} placeholder="Vehicle name" style={{ padding: "8px 10px", border: "1px solid var(--line)", borderRadius: 8 }} />
            <input value={newPlate} onChange={(e) => setNewPlate(e.target.value)} placeholder="Plate number" style={{ padding: "8px 10px", border: "1px solid var(--line)", borderRadius: 8 }} />
          </div>
          <div style={{ display: "flex", justifyContent: "flex-end", gap: 8, marginTop: 12 }}>
            <button className="button" onClick={() => setShowAdd(false)}>Cancel</button>
            <button className="button button--primary" onClick={handleAdd}>Save</button>
          </div>
        </div>
      </div>
    )}
    </>
  );
}