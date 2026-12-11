package kz.university.warehouse.entity;

/** Қозғалыс құжатының түрі (movements.movement_type CHECK шектеуімен сәйкес). */
public enum MovementType {
    IN,         // кіріс (жеткізушіден)
    OUT,        // шығыс (клиентке)
    TRANSFER,   // қоймааралық ауыстыру
    WRITE_OFF   // есептен шығару
}
