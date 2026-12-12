"""Historical chart data is not supported by PortableDex."""

from .canonical import make_failure


def has_native_candles(exchange: str) -> bool:
    return False


def handle_candles_operation(exchange_name, account, request):
    return make_failure(
        operation="candles",
        exchange=exchange_name,
        account=account,
        code="UNSUPPORTED_CANDLES",
        message="Historical candles are not supported by PortableDex.",
    )
