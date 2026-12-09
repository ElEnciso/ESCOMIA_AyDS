FROM tomcat:11.0-jdk21-temurin AS build
WORKDIR /app
COPY . .

RUN mkdir -p /app/build/WEB-INF/classes && \
    cp -r /app/web/* /app/build/ && \
    mkdir -p /app/build/WEB-INF/lib && \
    find /app/src/java -name "*.java" > /app/sources.txt && \
    javac -encoding UTF-8 \
      -cp "/usr/local/tomcat/lib/*:/app/build/WEB-INF/lib/*" \
      -d /app/build/WEB-INF/classes \
      @/app/sources.txt && \
    jar -cvf /app/ROOT.war -C /app/build .

FROM tomcat:11.0-jdk21-temurin
RUN rm -rf /usr/local/tomcat/webapps/* && \
    sed -i 's/port="8005"/port="-1"/' /usr/local/tomcat/conf/server.xml && \
    sed -i 's/port="8080"/port="${PORT:-8080}"/' /usr/local/tomcat/conf/server.xml
COPY --from=build /app/ROOT.war /usr/local/tomcat/webapps/ROOT.war
EXPOSE 8080
CMD ["catalina.sh", "run"]