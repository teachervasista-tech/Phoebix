"""Money formatting shared by every UI and the printed documents."""


def inr(value):
    """Rupee amount with Indian digit grouping (12,34,567.50)."""
    negative = value < 0
    whole, frac = f"{abs(value):.2f}".split(".")
    if len(whole) > 3:
        head, tail = whole[:-3], whole[-3:]
        groups = []
        while len(head) > 2:
            groups.insert(0, head[-2:])
            head = head[:-2]
        if head:
            groups.insert(0, head)
        whole = ",".join(groups + [tail])
    return f"{'-' if negative else ''}₹{whole}.{frac}"


def inr0(value):
    text = inr(value)
    return text[:-3] if text.endswith(".00") else text
