import pymysql

# Make Django 4.2 accept PyMySQL as the MySQLdb driver.
pymysql.version_info = (2, 2, 1, "final", 0)
pymysql.install_as_MySQLdb()
