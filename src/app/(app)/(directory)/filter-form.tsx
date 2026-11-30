import { noAutofill } from "@/lib/no-autofill";
import { Combobox } from "@/components/combobox";
import { AutoFilterForm, FilterDisclosure } from "@/components/filter-form";
import {
  Bar,
  Building,
  Incomplete,
  EventsAlt,
  LocationStar,
  Music,
  Network_1,
  Search as SearchIcon,
  Tag,
} from "@carbon/icons-react";
import { SearchClear } from "@/components/search-clear";
import { wordSetForTab } from "@/lib/connections/tabs";
import { AGES, CAPACITY, VENUE_TYPES, type VenueType } from "@/lib/connections/venue-details";
import { DEFAULT_TAB, type Tab } from "@/lib/connections/directory";
import { NO_STATUS, STATUSES, STATUS_WORDS } from "@/lib/connections/labels";
import { MISSING, missingFor, type DirectoryFilters } from "@/lib/connections/filters";
import { INSTRUMENTS, type Instrument } from "@/lib/affiliations/instruments";

// A plain GET form: works without JavaScript, and the URL is shareable.
// From 1280px the filter fields sit in the bar beside search (Figma
// Directory Bar); narrower, Filters opens them under it.
export function FilterForm({
  tab,
  filters: f,
  scenes,
  towns,
  instruments,
  showMissing,
  label,
  open,
  layoutToggle,
  add,
  clearHref,
  showLabel,
  sheetExtra,
}: {
  tab: Tab;
  filters: DirectoryFilters;
  scenes: {
    scene: { id: string; name: string };
    children: { id: string; name: string }[];
  }[];
  towns: (readonly [string, string])[];
  instruments: Instrument[];
  /** Missing (#321): moderators and admins. */
  showMissing: boolean;
  /** A label: On Our Roster in the status menu (#357). */
  label: boolean;
  open: boolean;
  layoutToggle: React.ReactNode;
  add: React.ReactNode;
  clearHref: string | null;
  showLabel: string;
  sheetExtra: React.ReactNode;
}) {
  // Plays (#140) is for people: on People and All, and only if anyone plays something.
  const showPlays = (tab === "people" || tab === "all") && (instruments.length > 0 || Boolean(f.instrument));
  const active = [
    f.statuses.length || f.noStatus || f.roster || f.localBills,
    f.scene,
    f.town,
    showPlays && f.instrument,
    f.ages,
    f.capacity,
    f.space,
    showMissing && f.missing,
  ].filter(Boolean).length;
  return (
    <AutoFilterForm
      action="/directory"
      role="search"
      aria-label="Search and filter the directory"
      className="bar-search"
    >
      {tab !== DEFAULT_TAB ? <input type="hidden" name="type" value={tab} /> : null}
      {/* The archived view keeps its half while you search and filter. */}
      {f.archived ? <input type="hidden" name="archived" value="1" /> : null}
      {/* An import's listings (#321) stay put while you search and filter them. */}
      {f.import ? <input type="hidden" name="import" value={f.import} /> : null}
      <FilterDisclosure
        initialOpen={open}
        active={active}
        clearHref={clearHref}
        showLabel={showLabel}
        sheetExtra={sheetExtra}
        after={
          <>
            {layoutToggle}
            {add}
          </>
        }
        search={<SearchBox defaultValue={f.q} />}
      >
        <FilterFields
          tab={tab}
          filters={f}
          scenes={scenes}
          towns={towns}
          instruments={instruments}
          showPlays={showPlays}
          showMissing={showMissing}
          label={label}
        />
      </FilterDisclosure>
    </AutoFilterForm>
  );
}

// Search by name. Enter searches.
function SearchBox({ defaultValue }: { defaultValue: string }) {
  return (
    <>
      <div className="search-field">
        <label htmlFor="f-q" className="sr-only">
          Search by Name
        </label>
        <SearchIcon size={16} aria-hidden="true" />
        <input
          {...noAutofill}
          id="f-q"
          name="q"
          type="search"
          placeholder="Search by Name"
          defaultValue={defaultValue}
          className="field"
          enterKeyHint="search"
        />
        <kbd className="search-hint" aria-hidden="true">
          Enter
        </kbd>
        <SearchClear inputId="f-q" />
      </div>
      {/* Enter searches. The filter boxes are text inputs too, which
          turns off a form's implicit submit unless it has a submit
          button, so keep one, out of sight and out of the tab order. */}
      <button type="submit" className="sr-only" tabIndex={-1} aria-hidden="true">
        Search
      </button>
    </>
  );
}

// The filters: status, scene, town, and what fits the tab (#140, #48, #321).
// Each one submits the form as soon as it's picked.
function FilterFields({
  tab,
  filters: f,
  scenes,
  towns,
  instruments,
  showPlays,
  showMissing,
  label,
}: {
  tab: Tab;
  filters: DirectoryFilters;
  scenes: {
    scene: { id: string; name: string };
    children: { id: string; name: string }[];
  }[];
  towns: (readonly [string, string])[];
  instruments: Instrument[];
  showPlays: boolean;
  showMissing: boolean;
  label: boolean;
}) {
  return (
    <div className={tab === "venues" ? "filter-fields filter-fields-venues" : "filter-fields"}>
      {/* Status replaces the old views: everyone, or one status. */}
      <label htmlFor="f-status" className="sr-only">
        Status
      </label>
      {/* Each filter keeps an icon, so it still says what it filters
          once a value replaces its placeholder. */}
      <span className="field-icon filter-status">
        <Tag size={16} aria-hidden="true" />
        <select
          id="f-status"
          name="status"
          className="field"
          defaultValue={
            f.roster
              ? "roster"
              : f.localBills
                ? "local_bills"
                : f.noStatus
                  ? "none"
                  : f.statuses.length === 1
                    ? f.statuses[0]
                    : ""
          }
        >
          {/* Everyone, Avoid last (#273). */}
          <option value="">Everyone</option>
          {STATUSES.map((st) => (
            <option key={st} value={st}>
              {STATUS_WORDS[wordSetForTab(tab)][st]}
            </option>
          ))}
          {/* Not sorted yet (#192). */}
          <option value="none">{NO_STATUS}</option>
          {/* A label's bands (#357): a shared fact, not a status, but this is where you'd look. */}
          {label || f.roster ? <option value="roster">On Our Roster</option> : null}
          {/* Up for Local Bills (#305): bands that said so. For promoters, and bands routing a tour. */}
          {tab === "bands" || tab === "all" || f.localBills ? (
            <option value="local_bills">Up for Local Bills</option>
          ) : null}
        </select>
      </span>
      <Combobox
        label="Scene"
        icon={<Network_1 size={16} />}
        labelClassName="sr-only"
        name="scene"
        multiple={false}
        placeholder="Scene"
        options={scenes.flatMap(({ scene, children }) => [
          {
            value: scene.id,
            label: scene.name,
            hint: children.length ? "and the scenes inside it" : undefined,
          },
          ...children.map((c) => ({
            value: c.id,
            label: c.name,
            depth: 1,
          })),
        ])}
        defaultValue={f.scene ? [f.scene] : []}
        autoSubmit
      />
      <Combobox
        label="Town"
        icon={<LocationStar size={16} />}
        labelClassName="sr-only"
        name="town"
        multiple={false}
        placeholder="Town"
        options={towns.map(([id, label]) => ({ value: id, label }))}
        defaultValue={f.town ? [f.town] : []}
        autoSubmit
      />
      {showPlays ? (
        <Combobox
          label="Plays"
          icon={<Music size={16} />}
          labelClassName="sr-only"
          name="plays"
          multiple={false}
          placeholder="Plays"
          options={instruments.map((i) => ({
            value: i,
            label: INSTRUMENTS[i],
          }))}
          defaultValue={f.instrument ? [f.instrument] : []}
          autoSubmit
        />
      ) : null}
      {/* Venue details (#48). */}
      {tab === "venues" ? <VenueFilters filters={f} /> : null}
      {/* Missing (#321): find gaps to fill in, for moderators and admins. */}
      {showMissing ? (
        <Combobox
          label="Missing"
          icon={<Incomplete size={16} />}
          labelClassName="sr-only"
          name="missing"
          multiple={false}
          placeholder="Missing"
          options={missingFor(tab).map((value) => ({
            value,
            label: MISSING[value],
          }))}
          defaultValue={f.missing ? [f.missing] : []}
          autoSubmit
        />
      ) : null}
    </div>
  );
}

// Venue details (#48): ages, size, and space.
function VenueFilters({ filters: f }: { filters: DirectoryFilters }) {
  return (
    <>
      <Combobox
        label="Ages"
        icon={<Bar size={16} />}
        labelClassName="sr-only"
        name="ages"
        multiple={false}
        placeholder="Ages"
        options={Object.entries(AGES).map(([value, label]) => ({
          value,
          label,
        }))}
        defaultValue={f.ages ? [f.ages] : []}
        autoSubmit
      />
      <Combobox
        label="Capacity"
        icon={<EventsAlt size={16} />}
        labelClassName="sr-only"
        name="cap"
        multiple={false}
        placeholder="Size"
        options={Object.entries(CAPACITY).map(([value, label]) => ({
          value,
          label,
        }))}
        defaultValue={f.capacity ? [f.capacity] : []}
        autoSubmit
      />
      {/* Space (#262): DIY, licensed, or one kind of room. */}
      <Combobox
        label="Space"
        icon={<Building size={16} />}
        labelClassName="sr-only"
        name="space"
        multiple={false}
        placeholder="Space"
        options={[
          { value: "diy", label: "Any DIY" },
          { value: "licensed", label: "Any licensed" },
          ...(Object.keys(VENUE_TYPES) as VenueType[]).map((t) => ({ value: t, label: VENUE_TYPES[t].label })),
        ]}
        defaultValue={f.space ? [f.space] : []}
        autoSubmit
      />
    </>
  );
}
