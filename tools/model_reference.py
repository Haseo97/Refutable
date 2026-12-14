"""Independent reference implementation of the treasury model.

Mirrors r/treasury/model.gno with Go integer semantics (truncating division),
so its numbers must match the realm exactly. Used to tune the paper and to
produce the expected values asserted in r/treasury/model_test.gno.

    python tools/model_reference.py              # default run + claim check
    python tools/model_reference.py churn=10 grants=250
"""
import sys

START_TOKENS, START_PRICE6, START_USERS = 40_000_000, 250_000, 20_000
VOLUME_PER_USER, MAX_USERS, HORIZON, PRICE6 = 2_000, 5_000_000, 48, 1_000_000
START_VALUE = START_TOKENS * START_PRICE6 // PRICE6

DOMAIN = {  # key: (default, min, max, step)
    "growth": (6, 0, 15, 1), "churn": (3, 0, 12, 1), "inflation": (8, 0, 40, 1),
    "fee": (30, 5, 100, 5), "grants": (150, 50, 400, 10), "elasticity": (5, 0, 10, 1),
}
DEFAULTS = {k: v[0] for k, v in DOMAIN.items()}


def qdiv(a, b):
    """Go-style integer division (truncates toward zero)."""
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b >= 0) else -q


def simulate(p):
    users, price, tokens = START_USERS, START_PRICE6, START_TOKENS
    rows, halted = [], 0
    for m in range(1, HORIZON + 1):
        net = (p["growth"] - p["churn"]) * 100
        users = max(0, min(users + qdiv(users * net, 10_000), MAX_USERS))
        fees = qdiv(users * VOLUME_PER_USER * p["fee"], 10_000)
        move = qdiv(p["elasticity"] * net, 10) - qdiv(p["inflation"] * 100, 12)
        price = max(1, price + qdiv(price * move, 10_000))
        tokens += qdiv((fees - p["grants"] * 1000) * PRICE6, price)
        if tokens <= 0:
            tokens, halted = 0, m
        rows.append(dict(month=m, users=users, price=price, fees=fees, tokens=tokens,
                         value=qdiv(tokens * price, PRICE6), grants=p["grants"] * 1000))
        if halted:
            break
    return rows, halted


def claims(p):
    rows, halted = simulate(p)
    c1 = not (halted and halted <= 36)
    c2 = len(rows) >= 12 and all(r["value"] * 5 >= START_VALUE for r in rows[:12])
    c3 = len(rows) >= 24 and rows[23]["fees"] >= rows[23]["grants"]
    return {"C1": c1, "C2": c2, "C3": c3}, rows, halted


if __name__ == "__main__":
    p = dict(DEFAULTS)
    for a in sys.argv[1:]:
        k, v = a.split("=")
        p[k] = int(v)
    verdicts, rows, halted = claims(p)
    for r in rows[::6] + rows[-1:]:
        print(r)
    print("halted:", halted, "claims:", verdicts)
