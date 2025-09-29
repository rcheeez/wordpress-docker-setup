FROM wordpress:6.7-apache

# Copy custom wp-content to the WordPress installation
COPY ./wordpress/wp-content /var/www/html/wp-content

# Set proper permissions for Apache
RUN chown -R www-data:www-data /var/www/html/wp-content
RUN chmod -R 755 /var/www/html/wp-content
