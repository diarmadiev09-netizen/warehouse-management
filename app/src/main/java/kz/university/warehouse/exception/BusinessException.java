package kz.university.warehouse.exception;

/** Бизнес-ереже бұзылды (мыс. қалдық жеткіліксіз, артикул бос емес) → HTTP 409. */
public class BusinessException extends RuntimeException {
    public BusinessException(String message) {
        super(message);
    }
}
