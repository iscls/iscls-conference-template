---
title: Photo Credits
layout: page
slide_id: 0
---

<h5 class="text-info mt-1 mb-3">Photo Credits</h5>
<p>The following slideshow photographs are from Wikimedia Commons. Copies have been resized and JPEG-compressed, and are cropped to fit the slideshow. Each photograph is available under the licence linked below.</p>

<div class="table-responsive">
    <table class="table table-sm">
        <thead>
            <tr><th scope="col">Photograph</th><th scope="col">Photographer</th><th scope="col">Licence</th></tr>
        </thead>
        <tbody>
            {% for slide in site.data.conference.slideshow %}
            {% if slide.license_url %}
            <tr>
                <td><a href="{{ slide.photographer_link | escape }}">{{ slide.description | escape }}</a></td>
                <td>{{ slide.photographer_name | escape }}</td>
                <td><a href="{{ slide.license_url | escape }}">{{ slide.license_name | escape }}</a></td>
            </tr>
            {% endif %}
            {% endfor %}
        </tbody>
    </table>
</div>
