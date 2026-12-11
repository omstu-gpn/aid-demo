package com.gabrielgua.realworld.infra.web;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

/**
 * Serves the React single-page application for client-side routes.
 *
 * <p>Spring Boot already serves {@code static/index.html} for {@code /}. Because the
 * frontend uses {@code createBrowserHistory}, every deep link must also return the
 * SPA shell so that react-router can take over on the client. This controller forwards
 * those routes (which never collide with the REST API paths such as {@code /articles},
 * {@code /profiles}, {@code /users}, {@code /tags}) to the bundled {@code index.html}.</p>
 */
@Controller
public class SpaController {

    @GetMapping({
            "/login",
            "/register",
            "/settings",
            "/editor",
            "/editor/{slug}",
            "/article/{slug}",
            "/@{username}",
            "/@{username}/favorites"
    })
    public String forwardToIndex() {
        return "forward:/index.html";
    }
}
