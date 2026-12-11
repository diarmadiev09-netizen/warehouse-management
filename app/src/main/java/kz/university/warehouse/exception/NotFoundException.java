package kz.university.warehouse.exception;

/** Ресурс табылмады → HTTP 404. */
public class NotFoundException extends RuntimeException {
    public NotFoundException(String resource, Object id) {
        super(resource + " табылмады (id=" + id + ")");
    }
}
