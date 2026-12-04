export type VehicleRecord = {
  id: string;
  name: string;
  plate: string;
  type: string;
  status: string;
  distance: string;
  image: string;
  department: string;
};

const KEY = "vista_vehicles_db";

const SEED: VehicleRecord[] = [
  { id: "1", name: "Toyota HiAce Commuter", plate: "SAB 2147", type: "Passenger Van", status: "Available", distance: "48,230 km", image: "TH", department: "Operations" },
  { id: "2", name: "Isuzu D-Max LS", plate: "CBN 8342", type: "Utility Pickup", status: "In Transit", distance: "35,894 km", image: "ID", department: "Engineering" },
  { id: "3", name: "Toyota Innova", plate: "NCP 5271", type: "MPV", status: "Reserved", distance: "51,207 km", image: "TI", department: "General Services" },
  { id: "4", name: "Mitsubishi L300", plate: "DGT 1964", type: "Utility Van", status: "Maintenance", distance: "72,510 km", image: "ML", department: "Warehouse" },
];

export function loadVehicles(): VehicleRecord[] {
  try {
    const raw = localStorage.getItem(KEY);
    if (!raw) {
      localStorage.setItem(KEY, JSON.stringify(SEED));
      return SEED;
    }
    return JSON.parse(raw) as VehicleRecord[];
  } catch {
    return SEED;
  }
}

export function saveVehicles(list: VehicleRecord[]): void {
  localStorage.setItem(KEY, JSON.stringify(list));
}

export function addVehicle(v: Omit<VehicleRecord, "id">): VehicleRecord {
  const list = loadVehicles();
  const rec: VehicleRecord = { ...v, id: String(Date.now()) };
  list.push(rec);
  saveVehicles(list);
  return rec;
}

export function updateVehicle(id: string, patch: Partial<VehicleRecord>): void {
  const list = loadVehicles().map((v) => (v.id === id ? { ...v, ...patch } : v));
  saveVehicles(list);
}

export function deleteVehicle(id: string): void {
  const list = loadVehicles().filter((v) => v.id !== id);
  saveVehicles(list);
}