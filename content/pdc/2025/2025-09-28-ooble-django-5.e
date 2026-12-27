Title: Ooble on Django 5.2, Celery 5.5
Topics: hetzner ooble django deployment admin


My web site Ooble has been running on on old version of Django for too long.
So I have upgraded it as part of moving it to my new server.


## Rearranging the code

Django projects consist of a collection of Python packages (directories).
The convention I am using for my Django projects is that they have their settings
file in a package whose name is the site name plus the suffix `site`—so the `jeremyday`
project has a `jeremydaysite` directory. The intention is to keep the site-specific
code separate from the `jeremyday` package that contains the apps used in the site.

It isn’t necessarily a great convention,
but I will stick with it for now.

This means the `linotak` folder in the
[Linotak] project needed the site-configuration parts split out in to a `ooblesite` package.
The disparity in the names is because Linotak is supposedly a generic link-blogging
app, and [Ooble] is a site powered by Linotak.

## Upgrading to current Django

Whereas I was previously stuck on a version of Django that was compatible with the latest
version of PostgreSQL my server would support, now I was able to upgrade to the
current version (5.2). There was a snag: normally one runs `python -Wall ./manage.py test`
to check for deprecations before upgrading to the next Django version. This was
impossible because Django 4.1.x does not run on Python 3.13! But it was OK—as
it turned out, blindly upgrading to Django 4.2 and the latest Django-environ worked
fine. After that upgrading one version at a time to the current version was straightforward.

The tests for some of the networking related code uses [Httpretty] to mock the
external web sites. The problem with this is that the project has not been maintained
in a while, and is now (with Python 3.13) causing warning messages because
it has not been updated for the new timezone-aware `datetime` types. So I have
replaced the use of Httpretty with [Responses], a utility library for mocking out the [Requests] Python library.


## Setting up on new server

Dependencies:

- PostgreSQL
- RabbitMQ
- ImageMagick 7 (which entails changing references to the `convert` command to `magick`)

For consistency we set up services with logins named after the site—a PostgreSQL
database `ooble` owned by PostgreSQL user `ooble`, and a similarly a RabbitMQ
virtual host `ooble` and user `ooble`.
The credentials are stored as environment variables in a `.env` file.

The `.env` file only needs to be readable by root
(since it will be read by [Systemd]). Which is nice, since it contains
secrets. So the following commands are run as root:

    SITE=ooble
    DOMAIN=ooble.uk
    ENV=/home/$SITE/etc/production.env

    secret_key=$(pwgen 40)
    cat >>$ENV <<@END
    LANG=en_GB.UTF-8
    SECRET_KEY=$secret_key
    @END
    chmod 700 $ENV

This is not a universal convention, it’s just the one I am following on my own
server. The important thing is to pick a short name for the site and use it for everything.
It reduces the number of things you have to remember.

### PostgreSQL

My default database for web apps is PostgreSQL. I do not think I am going to ever
create anything so large it requires a post-SQL database, and I am too lazy to
consider whether or not I should use SQLite instead.


    SITE=ooble
    ENV=/home/$SITE/etc/production.env

    apt install postgresql postgresql-client

    PW=$(pwgen 40)
    sudo -u postgres psql -c "create user $SITE with password '$PW';"
    sudo -u posrgres createdb -O $SITE $SITE

    echo >>$ENV DATABASE_URL=postgresql://$SITE:$PW@localhost/$SITE


###  Celery

[Celery] is the task queue used to coordinate asynchronous tasks.

One way to set up Celery is with the AMQP implementation [RabbitMQ]. Once RabbitMQ
is installed we need to create a user and a vhost.


    SITE=ooble
    ENV=/home/$SITE/etc/production.env

    PW=$(pwgen 40)
    rabbitmqctl add_user $SITE "$PW"
    rabbitmqctl add_vhost $SITE
    rabbitmqctl set_permissions -p $SITE $SITE ".*" ".*" ".*"

    echo >>$ENV CELERY_BROKER_URL=amqp://$SITE:$PW@localhost/$SITE


### More configuring

The server needs a few application specific settings, including the parent domain
of all the series domains.

    SITE=ooble
    DOMAIN=ooble.uk
    ENV=/home/$SITE/etc/production.env

    cat >>$ENV <<@END
    NOTES_DOMAIN=$DOMAIN
    NOTES_FETCH_LOCATORS=y
    IMAGES_FETCH_DATA=y
    MENTIONS_POST_NOTIFICATIONS=y
    MASTODON_POST_STATUSES=y
    @END

The directory `/home/$SITE/static` can be owned by root, if we don’t mind running
`./manage.py collectstatic` as root. The only process that needs to read them
is Nginx. But they are public files so they might as well be public.

    mkdir /home/$SITE/static
    chmod 755 /home/$SITE/static

    echo >>$ENV STATIC_ROOT=/home/$SITE/static
    echo >>$ENV STATIC_URL=https://static.$DOMAIN/


The directory `/home/$SITE/media` is writeable by the Gunicorn process
(user `ooble`) and readable by Nginx.

    mkdir /home/$SITE/media
    chown $SITE.www-data /home/$SITE/media
    chmod 750 /home/$SITE/media

    echo >>$ENV MEDIA_ROOT=/home/$SITE/media
    echo >>$ENV MEDIA_URL=https://media.$DOMAIN/

## Plumbing in to Nginx

Most of the rest of the setup is similar to the [previous post], reusing the
Systemd template units from before. The Nginx
configuration is more complicated for Ooble, because it uses per-series subdomains.
This conf file can be generated by a script that has the list of subdomains as
a parameter. This list is also needed by the script that generates the Certbot
command for all the domain names.


[previous post]: http://localhost:8001/pdc/2025/08/23.html
[linotak]: https://github.com/pdc/linotak
[httpretty]: https://httpretty.readthedocs.io/en/latest/
[responses]: https://pypi.org/project/responses/
[requests]: https://docs.python-requests.org/
[ooble]: https://pdc.ooble.uk/
[Systemd]: https://systemd.io
