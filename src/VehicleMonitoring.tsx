import {
  MapPin,
  MoreHorizontal,
  Search,
  SlidersHorizontal,
} from "lucide-react";

export default function VehicleMonitoring() {
  return (
    <>
      <section className="monitor-banner">
        <div>
          <span className="live-pill">
            <span /> Live fleet monitoring
          </span>
          <h2>3 vehicles are currently on the road</h2>
          <p>All active trips are operating within their scheduled time.</p>
        </div>
        <div className="monitor-map">
          <i className="route-line" />
          <span style={{ left: "14%", top: "58%" }}>A</span>
          <span style={{ left: "48%", top: "30%" }}>B</span>
          <span style={{ left: "78%", top: "61%" }}>C</span>
        </div>
      </section>
      <section className="panel content-panel">
        <div className="panel-heading">
          <div>
            <span className="panel-eyebrow">Active trips</span>
            <h3>Vehicles on the road</h3>
          </div>
          <div className="toolbar compact">
            <div className="search-field">
              <Search size={16} />
              <input placeholder="Search active trips..." />
            </div>
            <button>
              <SlidersHorizontal size={15} /> Filters
            </button>
          </div>
        </div>
        <div className="monitor-table table">
          <div className="table-head">
            <span>Vehicle / driver</span>
            <span>Destination</span>
            <span>Departed</span>
            <span>Expected return</span>
            <span>Status</span>
            <span />
          </div>
          {[
            [
              "Isuzu D-Max LS",
              "CBN 8342 · Roberto Dela Cruz",
              "North Substation",
              "09:40 AM",
              "02:30 PM",
              "In transit",
            ],
            [
              "Toyota HiAce Commuter",
              "SAB 2147 · Miguel Santos",
              "San Miguel District",
              "08:15 AM",
              "04:00 PM",
              "On schedule",
            ],
            [
              "Nissan Urvan Premium",
              "VCB 9321 · Antonio Reyes",
              "Cabanatuan City",
              "07:20 AM",
              "03:30 PM",
              "Returning",
            ],
          ].map((v) => (
            <div className="table-row" key={v[1]}>
              <span>
                <b>{v[0]}</b>
                <small>{v[1]}</small>
              </span>
              <span>
                <MapPin size={15} />
                {v[2]}
              </span>
              <span>{v[3]}</span>
              <span>{v[4]}</span>
              <span>
                <i className={`status status--${v[5].toLowerCase().replace(" ", "-")}`}>{v[5]}</i>
              </span>
              <button className="icon-button">
                <MoreHorizontal />
              </button>
            </div>
          ))}
        </div>
      </section>
    </>
  );
}
