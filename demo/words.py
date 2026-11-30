"""Căn chỉnh token theo khoảng trắng để hiển thị số lỗi và vị trí lỗi."""

from html import escape


def alignment(reference: str, hypothesis: str) -> list[tuple[str, str, str]]:
    ref, hyp = reference.split(), hypothesis.split()
    matrix = [[0] * (len(hyp) + 1) for _ in range(len(ref) + 1)]
    for i, row in enumerate(matrix):
        row[0] = i
    matrix[0] = list(range(len(hyp) + 1))
    for i, expected in enumerate(ref, 1):
        for j, actual in enumerate(hyp, 1):
            matrix[i][j] = min(
                matrix[i - 1][j] + 1,
                matrix[i][j - 1] + 1,
                matrix[i - 1][j - 1] + (expected != actual),
            )
    i, j = len(ref), len(hyp)
    result = []
    while i or j:
        if (
            i
            and j
            and matrix[i][j] == matrix[i - 1][j - 1] + (ref[i - 1] != hyp[j - 1])
        ):
            result.append(
                ("same" if ref[i - 1] == hyp[j - 1] else "sub", ref[i - 1], hyp[j - 1])
            )
            i, j = i - 1, j - 1
        elif i and matrix[i][j] == matrix[i - 1][j] + 1:
            result.append(("del", ref[i - 1], ""))
            i -= 1
        else:
            result.append(("ins", "", hyp[j - 1]))
            j -= 1
    return result[::-1]


def highlight(reference: str, hypothesis: str) -> str:
    result = []
    for kind, expected, actual in alignment(reference, hypothesis):
        if kind == "same":
            result.append(escape(actual))
        elif kind == "del":
            result.append(
                f'<del class="word-error" title="Thiếu từ" aria-label="Thiếu từ {escape(expected)}">{escape(expected)}</del>'
            )
        else:
            reason = f"Thay cho {expected}" if kind == "sub" else "Từ chèn thêm"
            result.append(
                f'<mark class="word-error" title="{escape(reason)}">{escape(actual)}</mark>'
            )
    return " ".join(result)
