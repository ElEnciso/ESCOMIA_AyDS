FROM eclipse-temurin:21-jdk AS build
RUN apt-get update && apt-get install -y ant
WORKDIR /app
COPY . .
RUN ant dist

FROM tomcat:11.0-jdk21-temurin
RUN rm -rf /usr/local/tomcat/webapps/*
COPY --from=build /app/dist/Cita_Hospitales.war /usr/local/tomcat/webapps/ROOT.war
EXPOSE 8080
CMD ["catalina.sh", "run"]