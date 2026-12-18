package ecommerce;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class EcommerceApiApplication {

	public static void main(String[] args) {
		SpringApplication.run(EcommerceApiApplication.class, args);
	}
}


//(Recordatorio para cuando hagas el deploy al VPS: anotate correr
// ALTER TABLE products ADD COLUMN image_url VARCHAR(255) NULL; en la base de producción antes de levantar el JAR, porque con ddl-auto: validate si falta esa columna Spring Boot no arranca).