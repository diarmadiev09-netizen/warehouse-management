package kz.university.warehouse;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * «Қоймадағы тауар қозғалысын есепке алу жүйесі» — негізгі класс.
 * {@code @SpringBootApplication} = @Configuration + @EnableAutoConfiguration + @ComponentScan.
 */
@SpringBootApplication
public class WarehouseApplication {

    public static void main(String[] args) {
        SpringApplication.run(WarehouseApplication.class, args);
    }
}
