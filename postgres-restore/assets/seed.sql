BEGIN;
CREATE TABLE public.migration_probe (
    id integer PRIMARY KEY,
    note text NOT NULL,
    amount_cents integer NOT NULL CHECK (amount_cents >= 0)
);
INSERT INTO public.migration_probe (id, note, amount_cents) VALUES
    (1, 'alpha', 125),
    (2, 'bravo', 800),
    (3, 'charlie', 1500);
COMMIT;
