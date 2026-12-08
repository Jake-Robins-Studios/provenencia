-- S20-22: each document part's comparison key, one "name<TAB>key" line per
-- part (searchindex.Column), written by searchindex.Upsert. ProjectionVersion 18 fills it on open.
ALTER TABLE catalog_search_docs ADD COLUMN field_keys TEXT NOT NULL DEFAULT '';
